# MorphHealth — Sicherheitskonzept (`SECURITY.md`)

**Fassung:** 1.0-rc3 (`de.themorpheus.morphhealth.local`)

---

## 1. Sicherheitsziele und Schutzumfang

MorphHealth verarbeitet sensible persönliche Gesundheitsdaten (Ernährung, Zyklusverlauf, Körpergewicht, Symptome und Notizen) lokal auf dem Gerät für genau einen Nutzer pro Installation.

Kernprinzipien:
- **Lokal-zuerst ohne Konten und Telemetrie:** Keine Registrierung, kein eigener Backend-Dienst, keine Werbung, keine Analyse-/Telemetrie-SDKs, keine Laufzeit-KI und keine Plattform-Gesundheitsberechtigungen (kein Health Connect, keine Kontakte, keine Kamera).
- **Verschlüsselung ruhender Daten:** Alle lokalen Gesundheitsdaten liegen ausschließlich authentifiziert verschlüsselt im Dateisystem. Keine Klartext-Gesundheitsdaten werden auf Datenträger geschrieben.
- **Portierbare, passphrasengeschützte Sicherungen:** Verschlüsselte `.mhbackup`-Archive sind geräteunabhängig und lassen sich auf einer frischen Installation mit neuem Geräteschlüssel wiederherstellen.
- **Nutzerkontrolle über Online-Anfragen:** Die einzige optionale Netzwerkfunktion ist der lesende Produktabruf über den Open-Food-Facts-Vertrag (`GET`, ausschließlich HTTPS). Die Online-Suche lässt sich jederzeit in den Einstellungen deaktivieren.
- **Sichere Komplettlöschung:** Das Löschen des gesamten lokalen Datenbestands überschreibt lokale Vault-Dateien mit Nullbytes, entfernt sie und rotiert den Android-Keystore-Schlüssel.

---

## 2. Kryptografische Verfahren und Schlüsselverwaltung

### 2.1 Lokale Datenspeicherung (Android-App und `./mh`)

Sowohl die Android-App als auch der lokale Wartungszugang `./mh` nutzen dieselbe Speicher-Engine (`app/lib/core/storage/encrypted_vault_store.dart` und `app/lib/core/crypto/vault_crypto.dart`).

- **Hauptschlüssel (`K_master`):** 32 zufällige Bytes (256 Bit).
  - **Android:** Beim ersten Start per `java.security.SecureRandom` erzeugt, anschließend mit einem nicht exportierbaren 256-Bit-AES-GCM-Schlüssel im `AndroidKeyStore` (Alias `de.themorpheus.morphhealth.vault_kek_v1`, `setRandomizedEncryptionRequired(true)`) verschlüsselt und im gerätegebundenen `noBackupFilesDir/vault_master_key.wrapped` abgelegt. `AndroidManifest.xml` deaktiviert Android Auto Backup und Device-to-Device-Transfer (`android:allowBackup="false"`, `backup_rules.xml`, `data_extraction_rules.xml`).
  - **Lokaler Wartungszugang (`./mh`):** Liest `K_master` direkt als exakt 32 rohe Bytes aus der per `--key-file` übergebenen Datei, die außerhalb von `--data-dir` liegt. Jede abweichende Dateilänge wird sofort abgewiesen.
- **Domänengetrennte Subkeys (HKDF-SHA256):**
  - Salt: UTF-8 `"morphhealth-vault-v1"`
  - `K_snapshot = HKDF-SHA256(K_master, salt, info="snapshot-aes-256-gcm", L=32)`
  - `K_wal      = HKDF-SHA256(K_master, salt, info="wal-aes-256-gcm", L=32)`
- **Authentifizierte Verschlüsselung:** **AES-256-GCM** mit frisch aus dem CSPRNG erzeugter 96-Bit-Nonce (12 Bytes) pro Snapshot-Schreibvorgang bzw. pro WAL-Frame und 128-Bit-Authentifizierungstag (16 Bytes).
- **Associated Data (AAD):** Die vollständigen binären Header-Bytes (Magic, Version, Flags/Sequenznummer, Nonce, Payload-Länge) werden als AAD authentifiziert. Manipulationen am Header, an der Reihenfolge von WAL-Frames oder am Chiffrat sowie ein falscher Schlüssel führen sofort zu `VaultCryptoException(authentication_failed)`.

### 2.2 Passphrasengeschützte Sicherungen (`.mhbackup`)

- **Schlüsselableitung:** **Argon2id** (speicherhart gegen GPU-/ASIC-Angriffe) mit Standardparametern:
  - `memory_kib = 32768` (32 MiB)
  - `iterations = 3`
  - `parallelism = 1`
  - `hash_length = 32` (256 Bit)
  - `salt`: 16 zufällige Bytes (CSPRNG) pro Sicherung
- **Verschlüsselung:** **AES-256-GCM** mit frischer 12-Byte-Nonce über gzip-komprimiertes kanonisches `morphhealth.portable`-JSON.
- **AAD-Bindung:** Format, Version, KDF-Algorithmus, alle KDF-Parameter (`memory_kib`, `iterations`, `parallelism`, `salt_b64`), Cipher, Kompression und `nonce_b64` werden als UTF-8-String über `|` verkettet und als GCM-AAD authentifiziert. Parameter-Downgrades oder Manipulationen werden bei der Entschlüsselung erkannt.
- **UI-Ausführung:** Die Argon2id-Berechnung läuft auf Android in einem Hintergrund-Isolate (`compute`), sodass die Oberfläche reaktionsfähig bleibt. Neue Sicherungen verlangen in der Oberfläche mindestens 8 Zeichen mit Bestätigung.

---

## 3. Dateiformate

### 3.1 Lokaler verschlüsselter Snapshot (`<data-dir>/vault.enc`)

Atomar über `vault.enc.tmp` + `flush()` + `rename()` geschrieben.

| Byte-Offset | Länge | Typ | Bedeutung |
|---|---:|---|---|
| `0..3` | 4 | ASCII | Magic `"MHV1"` (`4D 48 56 31`) |
| `4..5` | 2 | `uint16 BE` | Formatversion (`1`) |
| `6..7` | 2 | `uint16 BE` | Flags (`0x0001` = gzip-komprimiertes JSON) |
| `8..19` | 12 | Bytes | Zufällige AES-GCM-Nonce |
| `20..23` | 4 | `uint32 BE` | Länge des Chiffrats `N` |
| `24..(24+N-1)` | `N` | Bytes | AES-256-GCM-Chiffrat (AAD = Bytes `0..23`) |
| `(24+N)..(24+N+15)` | 16 | Bytes | AES-256-GCM-Tag |

### 3.2 Lokales verschlüsseltes Write-Ahead-Log (`<data-dir>/wal.enc`)

Für schnelle inkrementelle Schreibvorgänge (`O(1)` pro Eintrag). Nach 150 Frames (oder bei `portable.import` / Wiederherstellung) wird automatisch zu einem neuen `vault.enc` kompaktiert und `wal.enc` gelöscht.

Jeder Frame im Log:

| Byte-Offset (rel.) | Länge | Typ | Bedeutung |
|---|---:|---|---|
| `0..3` | 4 | ASCII | Magic `"MHW1"` (`4D 48 57 31`) |
| `4..11` | 8 | `uint64 BE` | Monoton steigende Sequenznummer ab `0` |
| `12..23` | 12 | Bytes | Zufällige AES-GCM-Nonce |
| `24..27` | 4 | `uint32 BE` | Länge des Chiffrats `N` |
| `28..(28+N-1)` | `N` | Bytes | AES-256-GCM-Chiffrat (UTF-8-JSON einer Mutation, AAD = Bytes `0..27`) |
| `(28+N)..(28+N+15)` | 16 | Bytes | AES-256-GCM-Tag |

### 3.3 Verschlüsselte Sicherung (`.mhbackup`)

Selbstbeschreibender UTF-8-JSON-Umschlag:

```json
{
  "format": "morphhealth.backup",
  "version": 1,
  "kdf": {
    "algorithm": "argon2id",
    "memory_kib": 32768,
    "iterations": 3,
    "parallelism": 1,
    "hash_length": 32,
    "salt_b64": "<16 bytes base64>"
  },
  "cipher": "aes-256-gcm",
  "compression": "gzip",
  "nonce_b64": "<12 bytes base64>",
  "ciphertext_b64": "<ciphertext base64>",
  "mac_b64": "<16-byte GCM tag base64>"
}
```

### 3.4 Portabler Datenexport (`morphhealth.portable`, JSON)

Maschinenlesbares unverschlüsseltes JSON-Dokument (Schema-Version `1`). Sowohl die App (expliziter Warnhinweis) als auch `./mh` (`"ack_plaintext": true`) fordern eine ausdrückliche Bestätigung vor der Klartextausgabe. Importe verlangen eine ausdrückliche Bestätigung zum vollständigen Ersetzen (`"confirm_replace": true`).

---

## 4. Netzwerksicherheit und Zertifikatsvertrauen

- **HTTPS-Pflicht:** `AndroidManifest.xml` setzt `android:usesCleartextTraffic="false"`. Sowohl `FoodApiConfig.normalizeOrigin`, `DartIoFoodHttpTransport` als auch `MainActivity.kt` (`httpsGet`) weisen Nicht-HTTPS-URLs strikt ab.
- **Unveränderte TLS-Prüfung:** Weder die App noch `./mh` deaktivieren Zertifikatsprüfungen oder setzen unsichere `badCertificateCallback`-Hooks.
  - Auf Android nutzt `MainActivity.kt` das systemeigene `HttpsURLConnection` (Android Conscrypt / System-CA-Store).
  - Unter Linux nutzt `./mh` den `dart:io` `HttpClient` mit System-CA-Vertrauen.
- **Ausschließlich lesende Produktabfragen:** Nur die in P08 definierten Endpunkte `GET {base}/api/v3.6/product/{barcode}.json` und `GET {base}/cgi/search.pl?...` werden angesprochen; es werden niemals persönliche Gesundheitsdaten übertragen.

---

## 5. Verwendete Bibliotheken (aus `app/pubspec.lock`)

| Bibliothek | Version | Zweck |
|---|---:|---|
| Flutter SDK / Dart SDK | 3.41.9 / 3.11.5 | UI-Framework, Laufzeit, `dart:io` (gzip, HTTPS) |
| `cryptography` | `2.9.0` | AES-256-GCM, HKDF-SHA256, Argon2id |
| `crypto` | `3.0.8` | Transitive Hash-Primitive |
| `intl` | `0.20.2` | Lokalisierungs-Unterstützung (`de` / `en`) |
| `path` | `1.9.1` | Sichere Pfadkonstruktion |
| Android Platform APIs | API 35 (minSdk 26) | `AndroidKeyStore`, `HttpsURLConnection`, Storage Access Framework (`ACTION_CREATE_DOCUMENT` / `ACTION_OPEN_DOCUMENT`) |

Es werden keine Drittanbieter-Native-Plugins für Keystore, Dateiauswahl, HTTP oder Analyse eingesetzt; die plattformspezifische Oberfläche beschränkt sich auf das prüfbare `MainActivity.kt`.

---

## 6. Bekannte Sicherheitsgrenzen

- **Laufzeitspeicher:** Während die App geöffnet ist, hält `HealthRepository` entschlüsselte Datensätze für schnelle Suche und Auswertung (bis 10.000+ Einträge) im Prozessspeicher. Dart besitzt keine garantierte Zeroisierung von `String`- oder Heap-Objekten; die App verlässt sich auf die Android-Prozessisolation und Gerätesperre.
- **Signierung der lokalen APK:** `artifacts/morphhealth.apk` ist als nicht-Store-Abgabe (P11) mit dem lokalen Debug-Keystore signiert, damit sie direkt per `adb install` getestet werden kann. Für eine produktive Verteilung wäre ein eigener Release-Signaturschlüssel erforderlich.
- **Unverschlüsselter JSON-Export:** Vom Nutzer ausdrücklich angeforderte JSON-Exporte sind im Klartext und liegen außerhalb der Kontrolle von MorphHealth, sobald sie über das Android Storage Access Framework gespeichert wurden.
- **Best-Effort-Überschreiben auf Flash-Speicher:** Das Null-Überschreiben bei der Datenlöschung entfernt Daten auf Dateisystemebene; aufgrund von Wear-Leveling auf Flash-Medien stellt zusätzlich die Rotation und Löschung des Android-Keystore-KEK sicher, dass etwaige verbliebene verschlüsselte Blöcke kryptografisch unlesbar werden.
