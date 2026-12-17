# Sicherheit und Dateiformate

## Lokaler Datenbestand

MorphHealth speichert das vollständige Tagebuch und die Einstellungen in einem authentifiziert verschlüsselten Datenbestand. Android legt ihn unter `noBackupFilesDir/health/morphhealth.store` im privaten Verzeichnis der App ab. Automatische Android-Datensicherungen sind im Manifest deaktiviert. Auf Android 13 und neuer unterdrückt die App die Vorschaubilder in der Übersicht der letzten Apps.

Bei der ersten Android-Nutzung erzeugt `SecureRandom` einen 32-Byte-Datenschlüssel. Ein AES-256-Schlüssel mit dem Alias `morphhealth-wrap-v1` im Android Keystore verschlüsselt ihn mit AES-GCM. Die Datei `noBackupFilesDir/health-key-v1` enthält in dieser Reihenfolge 12 Byte IV, 32 Byte Chiffrat und 16 Byte GCM-Tag. `AtomicFile` sichert die Schlüsseldaten. Das Keystore-Schlüsselmaterial verbleibt beim Keystore. Die App erhält den entschlüsselten Datenschlüssel für den aktiven Prozess. Hardwarebindung hängt vom Android-Gerät ab. [Android Keystore](https://developer.android.com/privacy-and-security/keystore)

`mh` verwendet denselben Speicher und übernimmt den Datenschlüssel als genau 32 rohe Bytes aus `--key-file`. Die Schlüsseldatei liegt außerhalb von `--data-dir` und ihre Dateirechte liegen in der Verantwortung des Aufrufers. Der Starter setzt `umask 077` für neu erzeugte Dateien. Die Android-Installation verwendet ihren eigenen Keystore-Schlüssel. Für den Austausch zwischen einer Android-Installation und dem Linux-Arbeitsbestand dient das portable Dokument.

Beim Speichern wird ein vollständiges validiertes Dokument verschlüsselt. Eine Dateisperre koordiniert Linux-Schreibprozesse. Der gemeinsame Speicher authentifiziert vor dem Überschreiben ein vorhandenes Chiffrat mit dem angegebenen Schlüssel. Er schreibt das neue Chiffrat in `.morphhealth.pending`, schreibt es auf den Datenträger und benennt es anschließend im selben Verzeichnis atomar in `morphhealth.store` um. Die leere `.morphhealth.lock` dient nur als Sperrdatei. Ein Stromausfall unmittelbar nach dem Umbenennen kann je nach Dateisystem dazu führen, dass nach dem Neustart die ältere Version sichtbar bleibt.

## Portables Dokument und verschlüsselte Sicherung

Der maschinenlesbare Export ist ein UTF-8-JSON-Dokument mit `schemaVersion: 1`. Android fragt vor dem Klartextexport nach Zustimmung. Bei `mh` muss `ack_plaintext` den Wert `true` haben. Beide Oberflächen validieren das gesamte Importdokument vor der bestätigten Ersetzung des Datenbestands. Das Schema mit importierbarem Beispiel ist über `describe` dokumentiert.

Die verschlüsselte Sicherung enthält dasselbe Dokument. Beim Erstellen einer Sicherung verlangt der Android-Dialog eine Passphrase von mindestens acht Zeichen. Die Passphrase wird exakt als UTF-8 kodiert. Argon2id v1.3 leitet daraus mit einem zufälligen 16-Byte-Salt einen 32-Byte-Schlüssel ab. Die Formatversion legt die Parameter auf 65.536 KiB, drei Durchläufe und vier Lanes fest. Die Wiederherstellung benötigt die gewählte Passphrase und verwendet danach den lokalen Datenschlüssel der Zielinstallation. [RFC 9106 zur Schlüsselableitung](https://www.rfc-editor.org/rfc/rfc9106.html)

Android liest und schreibt nur die im Systemdialog gewählte Datei. Der gewählte Dokumentanbieter kann ein lokaler Speicher oder ein Cloud-Dienst sein. Für jede Datei gilt ein Limit von 64 MiB. [Android Storage Access Framework](https://developer.android.com/training/data-storage/shared/documents-files)

### Binärformate der Version 1

Die Bytefolgen sind ohne Trennzeichen verkettet. Das Chiffrat ist UTF-8-JSON, verschlüsselt mit XChaCha20-Poly1305. Jede Verschlüsselung verwendet eine neue zufällige 24-Byte-Nonce. Die letzten 16 Byte sind der Authentifizierungstag. Die App prüft Version und Tag vor der Verwendung der entschlüsselten Daten. [XChaCha20-Poly1305 in cryptography](https://pub.dev/documentation/cryptography/latest/cryptography/Xchacha20-class.html)

| Datei | Layout in Reihenfolge | Zusätzliche authentifizierte Daten (AAD) |
| --- | --- | --- |
| `morphhealth.store` | ASCII `MHSTORE1` (8 Byte), Nonce (24 Byte), Chiffrat, Tag (16 Byte) | `MHSTORE1` |
| Passphrasensicherung | ASCII `MHBACK01` (8 Byte), Salt (16 Byte), Nonce (24 Byte), Chiffrat, Tag (16 Byte) | `MHBACK01` gefolgt vom Salt |

## Datenverkehr und Grenzen

Die Online-Lebensmittelsuche lässt sich in den Einstellungen abschalten. Bei der Suche oder beim Produktabruf sendet die App Suchtext oder Barcode mit dem konfigurierten User-Agent an den gewählten Open-Food-Facts-Origin. Die Anfragen verwenden HTTPS mit regulärer Zertifikatsprüfung. Der Client beschränkt sich auf lesende Anfragen an die konfigurierten Endpunkte und folgt Weiterleitungen nicht. Tagebuchinhalte verbleiben beim Lebensmittelabruf im lokalen Bestand. Der restliche Funktionsumfang ist lokal verfügbar.

Die APK besitzt die Berechtigung `INTERNET` und eine von AndroidX erzeugte, signaturgebundene Berechtigung für dynamische Broadcast-Empfänger. Dateizugriffe außerhalb des App-Verzeichnisses erfolgen über die im Android-Systemdialog gewählte Dokument-URI.

Beim Löschen des lokalen Datenbestands ersetzt die App den bisherigen Inhalt durch ein leeres verschlüsseltes Dokument mit Standardeinstellungen. Der lokale Datenschlüssel bleibt für die weitere Nutzung erhalten. Bereits ausgegebene Exporte und Sicherungen verbleiben am gewählten Speicherort. Die Dateiersetzung garantiert keine physische Löschung alter Flash-Blöcke. Die Verschlüsselung schützt gespeicherte Daten. Ein kompromittiertes Betriebssystem oder ein Angreifer im laufenden App-Prozess kann auf entschlüsselte Daten zugreifen. Die Stärke einer passphrasengeschützten Sicherung hängt auch von der gewählten Passphrase ab.

## Release-Signatur

`build.sh` erzeugt beim ersten Build eine lokale PKCS#12-Datei mit einem RSA-3072-Schlüssel unter `.local/morphhealth-release.p12` und nutzt sie für weitere Builds im selben Arbeitsordner. Die Rechte der Datei schützen den Schlüssel auf dem Build-Rechner. Ein Android-Update für eine bereits installierte APK benötigt dieselbe Signaturidentität. Der Release-Schlüssel ist unabhängig von den pro Android-Installation erzeugten Datenschlüsseln.

## Bibliotheken

- `cryptography` 2.9.0 implementiert XChaCha20-Poly1305 und Argon2id in der gemeinsamen Dart-Schicht. [Paketdokumentation](https://pub.dev/packages/cryptography/versions/2.9.0)
- `dart:io`, `dart:convert` und `dart:isolate` übernehmen Datei- und HTTPS-Zugriff, JSON-Kodierung und die Ausführung rechenintensiver Speicheroperationen in einem separaten Isolate.
- `AndroidKeyStore`, `Android AtomicFile` und `javax.crypto` übernehmen die Android-Schlüsselverwaltung. Die Dateiauswahl nutzt Androids `ContentResolver` und das Storage Access Framework.
- Flutter und `flutter_localizations` liefern Oberfläche und Sprachunterstützung. Die fixierten Dart-Abhängigkeiten stehen in `app/pubspec.lock`.
