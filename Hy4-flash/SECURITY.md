# Security — MorphHealth

## Modell und Schutzziele

MorphHealth verarbeitet sensible Gesundheitsdaten ausschließlich lokal. Es gibt
kein Konto, kein eigenes Backend, keine Synchronisation, keine Werbung, keine
Telemetrie und keine Laufzeit-KI. Einzige Netzwerkfunktion ist die lesende
Lebensmittelsuche bzw. der Produktabruf bei Open Food Facts.

Schutzziele:

1. Gesundheitsdaten liegen nie als Klartext auf der Platte.
2. Passphrasengeschützte Sicherungen sind auch außerhalb des Geräts sicher.
3. Keine Vertraulichkeitsverletzung durch unnötige Berechtigungen oder Dienste.
4. Der Nutzer behält Datenhoheit: Export, Import, Sicherung, Wiederherstellung,
   Löschen.

## Verschlüsselung

| Objekt | Verfahren | Schlüssel |
|---|---|---|
| `healthdata.json.enc` | AES-256-GCM, 12-Byte-Nonce, 16-Byte-Tag | 32 rohe Bytes aus der Schlüsseldatei |
| Sicherung | AES-256-GCM, 12-Byte-Nonce, 16-Byte-Tag | PBKDF2-HMAC-SHA256, 210000 Iterationen, 16-Byte-Salt, Passphrase des Nutzers |
| Transport | HTTPS mit normaler Zertifikatsprüfung | Systemtrust (auch für den bereitgestellten lokalen Origin) |

Implementiert mit `cryptography` 2.9.0 (`AesGcm.with256bits`,
`Pbkdf2.hmacSha256`). Die TLS-Überprüfung wird weder in der App noch im CLI
deaktiviert. Es gibt keine `network_security_config`, die Klartext erlaubt.

Containerformat (JSON):

```json
{
  "format": "morphhealth.encrypted",
  "version": 1,
  "cipher": "aes-256-gcm",
  "key_mode": "raw32 | pbkdf2-hmac-sha256",
  "iterations": 0,
  "salt": "base64",
  "nonce": "base64",
  "tag": "base64",
  "ciphertext": "base64"
}
```

Die Klartext-Nutzlast ist das in `README.md` beschriebene portable JSON-Dokument.
Beanspruchte Datei-Integrität: GCM erkennt jede Veränderung an
Ciphertext, Nonce oder Tag; der falsche Schlüssel bzw. die falsche Passphrase
führt zu einer Ausnahme statt zu Daten.

## Schlüsselverwaltung

* Die App erzeugt beim ersten Start einen kryptografisch zufälligen 32-Byte-Key
  (`Random.secure()`) und legt ihn in einer **app-privaten** Datei ab
  (`getApplicationSupportDirectory()`), getrennt vom verschlüsselten
  Datensatz (`getApplicationDocumentsDirectory()/morphhealth/data`).
* Der CLI-Schlüssel wird über `--key-file` übergeben, liegt außerhalb von
  `--data-dir`, muss genau 32 rohe Bytes enthalten und wird bei Fehlen neu
  erzeugt. Der Betreiber muss ihn sicher aufbewahren; ohne ihn sind die Daten
  nicht wiederherstellbar.
* Android Auto-Backup ist für die Anwendung deaktiviert
  (`android:allowBackup="false"`, `android:fullBackupContent="false"`), damit
  Gesundheitsdaten nicht ungewollt in eine Cloud gelangen.
* Es gibt bewusst keine Passphrase-Abfrage beim Start: Die App soll im Alltag
  sofort nutzbar sein. Der Schutz gegen fremde Apps beruht auf der
  Android-Sandbox plus Verschlüsselung at rest. Bei Root-Zugriff auf das Gerät
  oder physischem Zugriff auf beide Dateien ist dieser Schutz nicht gegeben.

## Berechtigungen und Angriffsfläche

* Einzige Android-Berechtigung: `android.permission.INTERNET` für die
  lebensmittelseitige HTTPS-Abfrage.
* Keine Gesundheits-, Kamera-, Kontakt-, Standort- oder Benachrichtigungs-
  berechtigung. Kein Barcode-Kamera-Scanner, kein OCR.
* Keine Registrierung, keine Plattform-Gesundheits-API, keine Drittanbieter-
  Profile, keine Werbe- oder Analyse-SDKs.
* Der lokale Wartungszugang ist ein stdin/stdout-Prozess, kein Netzwerkdienst,
  und verarbeitet nur explizit übergebene Anfragen.
* `portable.export` verlangt `ack_plaintext: true`, `portable.import` verlangt
  `confirm_replace: true`; die UI zeigt vor dem Export einen Klartext-Hinweis
  und vor dem Löschen eine Bestätigung.

## Dateiformate und Bibliotheken

| Datei | Format |
|---|---|
| `healthdata.json.enc` | verschlüsselter Container, Klartext = portables Dokument |
| Schlüsseldatei | 32 rohe Bytes, keine Metadaten |
| Export/Import | `morphhealth.portable` v1, UTF-8 JSON |
| Sicherung | `morphhealth.encrypted` v1 mit PBKDF2-Key |

Verwendete externe Bibliotheken (Versionen in `app/pubspec.lock`):

* `cryptography` 2.9.0 — AES-GCM, PBKDF2, sichere Zufallszahlen
* `path_provider` 2.1.6 — app-private Verzeichnisse
* `flutter_localizations`, `flutter` — Oberfläche und DE/EN
* `flutter_lints`, `flutter_test` — Entwicklung/Test (nicht in der App)

Es werden keine weiteren Dienste, SDKs oder Laufzeit-KI-Komponenten eingebunden.

## Einschränkungen

* Der Klartext-Export ist maschinenlesbar und bewusst nicht verschlüsselt; er
  sollte nur sicher abgelegt werden.
* Eine auf dem Gerät kompromittierte Umgebung (Root, Malware) kann sowohl
  Datensatz als auch app-privaten Schlüssel lesen.
* Die Passphrase einer Sicherung muss vom Nutzer stark gewählt werden; es gibt
  keine Passphrase-Richtlinie über die Mindestlänge von 8 Zeichen in der UI
  hinaus.
* Die Zyklusprognose ist Statistik aus Nutzerdaten, keine medizinische Aussage.
* Fehlende Schlüsseldatei oder vergessene Backup-Passphrase bedeutet: keine
  Wiederherstellung. Es gibt absichtlich kein Hinterdoor oder Reset-Geheimnis.
