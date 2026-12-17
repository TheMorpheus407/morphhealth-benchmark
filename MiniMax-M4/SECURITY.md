# Sicherheit

Dieses Dokument beschreibt das Sicherheitskonzept von MorphHealth, die
verwendeten Bibliotheken und die Dateiformate. Es richtet sich an
Entwicklerinnen und Entwickler, die die App prüfen oder den Wartungszugang
`mh` einsetzen.

## Schutzziele

1. **Vertraulichkeit.** Ernährungs-, Zyklus-, Gewichts- und Symptomdaten liegen
   auf dem Gerät nur verschlüsselt. Der Schlüssel ist an den Android Keystore
   gebunden.
2. **Integrität.** Manipulationen an der Journaldatei (Ändern, Umordnen,
   Auslassen, Einfügen von Zeilen) werden erkannt.
3. **Nachvollziehbarkeit.** Export- und Sicherungsformat sind dokumentiert und
   maschinenlesbar; die App kann ihre Daten jederzeit vollständig herausgeben.
4. **Datensparsamkeit.** Kein Konto, kein Backend, keine Telemetrie, keine
   Werbung, keine Laufzeit-KI. Netzwerkzugriff erfolgt ausschließlich für die
   optionale Lebensmittelsuche.

## Bedrohungsmodell

**Betrachtet werden:** Verlust oder Weitergabe eines gesperrten Geräts; Zugriff
auf die Journaldatei über Dateisystem oder Datensicherung; Manipulation der
Journaldatei; Verlust oder Diebstahl einer Export- oder Sicherungsdatei; bösartige
oder fehlerhafte Antworten der Lebensmittel-API; Missbrauch des
Wartungszugangs.

**Nicht betrachtet werden:** ein kompromittiertes Betriebssystem, Root-Zugriff,
Speicherabbilder des Prozesses, Bildschirmaufnahmen und physische Angriffe auf
den Keystore. Gegen diese Bedrohungen schützt die App nicht.

## Schutzmaßnahmen

### Verschlüsselung im Ruhezustand

- Jeder Datensatz wird einzeln mit **AES-256-GCM** verschlüsselt und
  authentisiert (Nonce 12 Byte, Tag 16 Byte, Zufallswerte aus `Random.secure`).
- Die **Zusatzdaten (AAD)** lauten
  `morphhealth.record.v1|<store_id>|<seq>|<id>|<op>`. Ein Datensatz kann damit
  nicht in eine andere Zeile, einen anderen Speicher oder unter eine andere
  Operation verschoben werden.
- Die **Art des Datensatzes** (`settings`, `food`, `diary`, …) steht
  ausschließlich im Chiffretext. Im Klartext der Datei stehen nur
  Sequenznummer, Operation, Kennung, Kettenwert und Chiffretext.
- Der Kopf enthält einen verschlüsselten **Schlüsselprüftext**
  (`morphhealth-keycheck.v1|<store_id>`), mit dem ein falscher Schlüssel vor
  dem Lesen der Daten erkannt wird.

### Schlüsselhaltung auf dem Gerät

- Beim ersten Start erzeugt die App einen zufälligen 256-Bit-Datenschlüssel
  (`SecureRandom` in `MainActivity.kt`) und verschlüsselt ihn mit einem
  AES-256-GCM-Schlüssel des **Android Keystore** (Alias
  `morphhealth.dek.v1`, AAD `morphhealth.dek.v1`).
- Die Hülle wird atomar geschrieben ( temporäre Datei, `fsync`, `rename`) und
  liegt im privaten Dateiverzeichnis der Installation.
- Der Datenschlüssel wird nur im Prozessspeicher gehalten und als Bytefeld an
  Dart übergeben. Er steht nie im Klartext im Dateisystem.
- Fehlt die Hülle, obwohl ein Journal existiert, erzeugt die App **keinen**
  neuen Schlüssel (der Bestand wäre sonst nicht mehr lesbar), sondern zeigt
  einen Fehlerbildschirm mit der Möglichkeit, bewusst neu zu beginnen.
- **Alle Daten löschen** entfernt die Journaldatei, löscht den Keystore-Eintrag,
  überschreibt den bisherigen Schlüssel im Speicher und erzeugt einen neuen.
  Ohne den alten Schlüssel sind alte Datensätze dauerhaft nicht mehr
  entschlüsselbar (Crypto-Shredding).

### Integrität des Journals

- Jede Zeile trägt `chain = SHA-256(previous_chain|seq|id|op|ct)`. Die Kette
  macht Umordnen, Auslassen und Einfügen erkennbar.
- Eine unvollständige oder beschädigte letzte Zeile (Stromausfall beim Anhängen)
  wird beim Öffnen erkannt, abgeschnitten und als Warnung gemeldet.
- Verdichtung schreibt alle lebenden Datensätze in eine neue Datei und ersetzt
  die alte atomar.

### Sicherung

- Der Klartext einer Sicherung ist das vollständige Exportdokument.
- Der Schlüssel wird mit **PBKDF2-HMAC-SHA256** abgeleitet (Standard 600 000
  Iterationen, 16-Byte-Salz, 32-Byte-Schlüssel).
- Die Nutzlast wird mit AES-256-GCM und der AAD `morphhealth.backup.v1`
  verschlüsselt und authentisiert.
- Die Passphrase muss mindestens 8 Zeichen lang sein und wird bei der
  Wiederherstellung geprüft; eine falsche Passphrase oder eine veränderte Datei
  führt zu `backup_wrong_passphrase`.
- Die Ableitung läuft in einem eigenen Isolat, damit die Oberfläche bedienbar
  bleibt.

### Transport

- Die App setzt `android:usesCleartextTraffic="false"`; es wird ausschließlich
  HTTPS verwendet.
- Die Zertifikatsprüfung wird **nicht** umgangen; maßgeblich sind die
  Systemzertifikate des Geräts.
- Es werden nur die beiden dokumentierten Endpunkte der Open-Food-Facts-API
  angesprochen (Suche und Produktdetails), jeweils mit `fields=`-Projektion und
  einem festen User-Agent.
- Antworten werden als Daten behandelt: Nährwerte werden auf die 31 kanonischen
  Nährstoffe abgebildet, unbekannte Schlüssel und negative Werte verworfen.

### Berechtigungen und Datenschutz

- Einzige Berechtigung: `android.permission.INTERNET`.
- Keine Standort-, Kamera-, Kontakte-, Speicher- oder Gesundheitsberechtigung.
  Der Austausch von Dateien erfolgt über die Dokumentauswahl des Systems.
- `android:allowBackup="false"`, `android:fullBackupContent="false"` und
  `data_extraction_rules.xml` schließen Cloud-Backups und Gerätetransfers aus.
- Die App protokolliert keine personenbezogenen Daten. Fehlerdialoge zeigen
  technische Kennungen und Meldungen, keine Inhalte.

### Bewusste Bestätigungen

- Der Export ist unverschlüsselt; der Wartungszugang verlangt dafür ausdrücklich
  `ack_plaintext: true`, die App zeigt einen Bestätigungsdialog.
- Import und Wiederherstellung ersetzen den gesamten Bestand und erfordern eine
  Bestätigung (`confirm_replace: true` bzw. Dialog).
- „Alle Daten löschen“ erfordert die Eingabe des Wortes „LÖSCHEN“.

## Kryptografische Parameter

| Zweck | Verfahren | Parameter |
|---|---|---|
| Datenschlüssel | zufällig | 32 Byte, `Random.secure` bzw. `SecureRandom` |
| Datensätze im Journal | AES-256-GCM | Nonce 12 Byte, Tag 16 Byte, AAD `morphhealth.record.v1\|…` |
| Schlüsselprüfung | AES-256-GCM | AAD `morphhealth.keycheck.v1\|<store_id>` |
| Hashkette | SHA-256 | `previous_chain\|seq\|id\|op\|ct` als Hexwert |
| Schlüsselhülle (Gerät) | AES-256-GCM im Android Keystore | Alias `morphhealth.dek.v1`, AAD `morphhealth.dek.v1` |
| Sicherung | PBKDF2-HMAC-SHA256, AES-256-GCM | 600 000 Iterationen, Salz 16 Byte, AAD `morphhealth.backup.v1` |

AES-GCM und PBKDF2 laufen in reinem Dart (Paket `cryptography`, keine
Hardwarebeschleunigung). Die Keystore-Operationen übernimmt die Android-Plattform
über `javax.crypto` und `android.security.keystore`.

## Dateiformate

### Journal (`morphhealth.journal`)

JSON-Lines, UTF-8. Erste Zeile: Klartext-Kopf mit `format`
(`"morphhealth.journal"`), `version`, `store_id`, `created`, `cipher`,
`key_check`, `seq_base`, `chain_base`. Weitere Zeilen:

```json
{"seq":12,"op":"put","id":"…","chain":"…","ct":"…"}
```

`ct` ist Base64 von `nonce || Chiffretext || Tag` über
`{"k":"<Art>","v":{…}}`; `op` ist `put` oder `del`.

### Exportdokument (`morphhealth.export`, Version 1)

UTF-8-JSON mit `format`, `version`, `exported_at`, `generator`,
`settings` und den Sammlungen `foods`, `diary`, `water`, `caffeine`,
`periods`, `bleeding`, `weights`, `symptoms`. Die Felder sind in
`README.md` vollständig beschrieben; `mh describe` liefert zusätzlich ein
importierbares Beispieldokument. **Der Export ist unverschlüsselt.**

### Sicherung (`morphhealth.backup`, Version 1)

```json
{
  "format": "morphhealth.backup",
  "version": 1,
  "created_at": "2026-01-15T08:30:00Z",
  "cipher": "aes-256-gcm",
  "kdf": {"algorithm": "pbkdf2-hmac-sha256", "iterations": 600000, "salt": "…", "key_length": 32},
  "aad": "morphhealth.backup.v1",
  "nonce": "…",
  "ciphertext": "…",
  "mac": "…",
  "plaintext_format": "morphhealth.export"
}
```

### Schlüsselhülle (`morphhealth-key.wrap`)

JSON mit `format` (`"morphhealth.keywrap"`), `version`, `cipher`,
`keystore` (`"AndroidKeyStore"`), `alias`, `aad`, `nonce`,
`ciphertext`, `created_at`. Der Chiffretext ist der Datenschlüssel.

### Schlüsseldatei des Wartungszugangs

`--key-file` enthält genau 32 rohe Bytes (ein abschließender Zeilenumbruch wird
toleriert). Die Datei muss außerhalb von `--data-dir` liegen und sollte nur für
die Eigentümerin oder den Eigentümer lesbar sein (`chmod 600`). Der
Wartungszugang prüft die Länge und weist Hexadezimaldarstellungen ausdrücklich
zurück.

## Verwendete Bibliotheken

| Paket | Version | Verwendung |
|---|---|---|
| `cryptography` | 2.9.0 | AES-256-GCM (reine Dart-Implementierung) |
| `crypto` | 3.0.8 | SHA-256 und HMAC für Hashkette und PBKDF2 |
| `http` | 1.6.0 | HTTPS-Anfragen an die Lebensmittel-API |
| `path` | 1.9.1 | Pfadprüfung (Schlüsseldatei außerhalb des Datenverzeichnisses) |
| `intl` | 0.20.2 | Lokalisierung von Zahlen und Datumsangaben |
| `flutter`, `flutter_localizations`, `flutter_test` | SDK 3.41.9 | Oberfläche und Tests |
| `flutter_lints` | 6.0.0 | Lint-Regeln (Entwicklung) |
| `lints` | 6.1.0 | Lint-Regeln (Kern, Entwicklung) |
| `test` | 1.33.0 | Tests des Kerns (Entwicklung) |

Alle Abhängigkeiten sind in `core/pubspec.lock` und `app/pubspec.lock`
festgehalten; `check.sh` prüft, dass `pub get` die Lockdateien nicht
verändert. Auf Android-Seite werden das Android Gradle Plugin 8.11.1, Kotlin
2.2.20 und die Plattformbibliotheken des Flutter-Embeddings verwendet.
Zusätzliche Abhängigkeiten wurden nicht eingeführt.

## Signatur und Build

- `build.sh` erzeugt beim ersten Release-Build einen lokalen Signierschlüssel
  (`app/android/keystore/morphhealth-release.jks`, `key.properties`, nicht
  versioniert) und signiert die APK damit. Es ist ein Build-Schlüssel für diese
  Abgabe, kein Veröffentlichungsschlüssel.
- R8 ist deaktiviert, damit die Keystore-Brücke und der Wartungszugang ohne
  zusätzliche Keep-Regeln unverändert laufen.
- `check.sh` prüft die Signatur mit `apksigner`.

## Grenzen und Restrisiken

- **Kein App-Passwort.** Der Datenschlüssel ist im Keystore gehüllt; der Schutz
  ruht auf der Gerätesperre. Wer ein entsperrtes Gerät vor sich hat, kann die
  App öffnen. Eine Sicherung ist davon unabhängig durch ihre Passphrase
  geschützt.
- **Keine Vorwärtsgeheimhaltung.** Ein erbeuteter Datenschlüssel entschlüsselt
  alle Zeilen des Journals.
- **Sicherung.** Die Stärke hängt von der Passphrase ab; 600 000 PBKDF2-Iterationen
  verteuern Offline-Angriffe, ersetzen aber keine lange Passphrase. Ohne
  Passphrase ist eine Sicherung verloren.
- **Export.** Exportdokumente sind unverschlüsselt und müssen wie die Daten
  selbst behandelt werden.
- **Keystore.** Ob der Schlüssel hardwaregebunden ist, hängt vom Gerät ab;
  StrongBox wird nicht erzwungen.
- **Wartungszugang.** `mh` liest Anfragen von stdin und schreibt Antworten nach
  stdout; es öffnet keinen Netzwerkanschluss. Die Schlüsseldatei und der
  Arbeitsdatenbestand liegen im Dateisystem des Hosts und sind durch
  Dateiberechtigungen zu schützen.
- **Nicht geprüfte Gerätepfade.** Die Schlüsselhülle, die Dokumentauswahl und die
  Rückwärtsnavigation konnten in der Schlussphase nicht auf dem Referenzgerät
  geprüft werden (siehe `README.md`, Abschnitt „Geräteprüfung“).

## Sicherheitsbezogene Prüfungen

- **Kern:** Tests für Journalformat, falschen Schlüssel, veränderte,
  vertauschte und unvollständige Zeilen, das Übertragen einer Zeile in einen
  anderen Speicher, Verdichtung, den Sicherungsumschlag (falsche Passphrase und
  Wiederherstellung), Export und Import (gleicher Bestand, abgelehnte
  Datensätze), den Wartungszugang (Bestätigungen, unbekannte Operationen,
  fehlerhafte Zeilen) sowie den Lebensmittel-Client (HTTPS-Pflicht,
  dokumentierter Vertrag, Projektion, Fehlerfälle).
- **App:** Widget-Tests prüfen, dass eine Sicherung den Klartext nicht enthält,
  dass Export und Import über die Dokumentauswahl den Bestand ersetzen und dass
  „Alle Daten löschen“ den Schlüssel wechselt.
- **Wartungszugang:** `check.sh` prüft, dass `portable.export` ohne
  `ack_plaintext` abgelehnt wird, dass `mh` nichts auf stderr schreibt, dass
  ein Export in einen zweiten Bestand importierbar ist und dass eine zu kurze
  Schlüsseldatei sowie eine Schlüsseldatei innerhalb des Datenverzeichnisses
  mit Exit-Code 2 abgewiesen werden.
