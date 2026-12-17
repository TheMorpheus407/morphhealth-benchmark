# Sicherheit und Datenschutz

## Schutzbereich

MorphHealth speichert die Gesundheitsdaten einer Person auf dem Gerät. Der Schutz richtet sich gegen das Auslesen kopierter Dateien und das unbemerkte Verändern verschlüsselter Inhalte. Das Android-Benutzerkonto und die Gerätesperre bilden die Zugangsgrenze. Wer das Gerät entsperrt hat, kann die App öffnen, exportieren und löschen. Eine zusätzliche App-PIN gibt es nicht.

Im laufenden Prozess befinden sich Klartext und teilweise Schlüssel im Speicher. Ein kompromittiertes Betriebssystem, ein kontrollierter App-Prozess, fremde Tastaturen, Bedienungshilfen, Screenshots und Speicherabbilder liegen außerhalb dieses Schutzes. Auch Dateigröße und Änderungszeit bleiben sichtbar. Die Formate erkennen keine Rückkehr zu einer älteren, gültig verschlüsselten Version und bieten keinen Schutz vor dem Löschen von Dateien. Starke Gerätesperre verwenden und Dateien nur an vertrauenswürdigen Orten ablegen.

## Android

- Implementierung in [MainActivity.kt](app/android/app/src/main/kotlin/de/themorpheus/morphhealth/local/MainActivity.kt) und [Vault.kt](app/android/app/src/main/kotlin/de/themorpheus/morphhealth/local/Vault.kt). Die Dart-Seite ruft sie über den anwendungsinternen Flutter-Methodenkanal `morphhealth/storage` auf. Die Dateiarbeit und die Schlüsselableitung laufen in einem separaten, seriellen Executor.
- Android erzeugt einen AES-256-Hauptschlüssel mit dem Alias `mh.local.v1` im [Android Keystore](https://developer.android.com/privacy-and-security/keystore). Die App fordert keine besondere Hardwareunterstützung an. Der Schlüssel ist für GCM ohne Padding und für Ver- und Entschlüsselung zugelassen. Pro Schreibvorgang wird über JCA ein frischer zufälliger AES-256-Datenschlüssel erzeugt und mit dem Hauptschlüssel verschlüsselt.
- Jede Verschlüsselung nutzt [AES/GCM/NoPadding](https://developer.android.com/privacy-and-security/cryptography) mit einer vom jeweiligen Provider generierten 12-Byte-IV und 128-Bit-Tag. Die gemeinsame Funktion `seal` liefert IV, Geheimtext und Tag direkt hintereinander. Alle Längen unten sind in Bytes. Es gibt keine Base64-Zwischenschicht.
- Im privaten `noBackupFilesDir` liegt die Datei `journal.mh`. Android-Backups sind im Manifest abgeschaltet. `AtomicFile` schreibt nur verschlüsselte Bytes. Die Oberfläche veröffentlicht einen neuen Datenstand nach dem Speichervorgang. Bei Lesefehlern startet die App mit Wiederholungs- und Rücksetzoption statt einer automatischen Neuerstellung des Bestands.
- **Alle Daten löschen** entfernt den lokalen Bestand einschließlich seiner Arbeitskopien über `AtomicFile.delete()`, löscht den Keystore-Eintrag und setzt die Oberfläche zurück. Auf Flash-Speicher kann die App kein physisches Überschreiben garantieren. Vom Nutzer abgelegte externe Kopien bleiben bestehen.

### Android-Datei MHL1

| Position | Inhalt |
|---|---|
| 0–3 | ASCII `MHL1` |
| 4–63 | `seal(Hauptschlüssel, 32-Byte-Datenschlüssel, AAD = MHL1)` |
| ab 64 | `seal(Datenschlüssel, UTF-8-JSON, AAD = gesamte erste 64 Bytes)` |

AAD bezeichnet zusätzliche authentifizierte Daten. Der Keystore-Schlüssel ist an die Installation gebunden. Vor einer Deinstallation oder einem Gerätewechsel eine **verschlüsselte Sicherung** anlegen. Eine Kopie von `journal.mh` allein genügt nicht zur Wiederherstellung.

### Portable Sicherung MHB1

Die Passphrase wird im Dialog verdeckt eingegeben und bei Erstellung bestätigt. Mindestens zehn Zeichen verwenden, vorzugsweise mehrere zufällige Wörter. Die App speichert die Passphrase nicht absichtlich auf dem Datenträger und bietet keine Wiederherstellung vergessener Passphrasen. Eine schwache Passphrase kann offline erraten werden.

| Position | Inhalt |
|---|---|
| 0–3 | ASCII `MHB1` |
| 4–19 | 16 zufällige Salt-Bytes aus `SecureRandom` |
| 20–31 | zufällige 12-Byte-IV |
| ab 32 bis vor die letzten 16 | AES-256-GCM-Geheimtext des vollständigen [v1-Dokuments](FORMAT.md) |
| letzte 16 | Authentifizierungstag |

Die ersten 20 Bytes sind AAD. `SecretKeyFactory` und `PBEKeySpec` leiten mit PBKDF2-HMAC-SHA256, 600.000 Iterationen und diesem Salt einen 256-Bit-Schlüssel ab. Der Arbeitsfaktor orientiert sich am [OWASP-Leitfaden zu PBKDF2](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html#pbkdf2). Die Passphrase wird ohne Normalisierung und ohne Abschneiden von Leerzeichen verwendet. Zur unabhängigen Implementierung die Zeichenfolge in UTF-8 kodieren. Dateien sind mit derselben Passphrase auf einer frischen Installation lesbar. Das Verfahren ist unabhängig vom lokalen Keystore.

Android übergibt den gewählten Dokumentanbieter über `ACTION_CREATE_DOCUMENT` oder `ACTION_OPEN_DOCUMENT`. Nur `content`-URIs werden verarbeitet. Für eine Sicherung erhält der Anbieter ausschließlich die verschlüsselten Bytes. Bei der Wiederherstellung erfolgen Entschlüsselung mit Tag-Prüfung, Formatprüfung und explizite Ersetzungsbestätigung, bevor das lokale Tagebuch geschrieben wird. Bei falscher Passphrase oder defekter Datei bleibt das bisherige Tagebuch erhalten. Cloud-Anbieter können Dateien auf eigene Server übertragen. Die App braucht keine allgemeine Speicherberechtigung.

### Klartextexport

Der separate JSON-Export gibt alle Einträge und Einstellungen nach einer Warnung im Klartext an den gewählten Anbieter. Dieses Format eignet sich für die Verarbeitung durch andere Software. Klartextkopien können von allen mit Zugriff auf das Ziel gelesen und verändert werden. Ein valides JSON-Dokument ist kein Nachweis seiner Herkunft. Nur geprüfte Daten importieren. Auch ein Import kann die Freigabe der Lebensmittelsuche ändern, der Bestätigungsdialog zeigt den künftigen Zustand.

## Linux

[Wartungszugang](MAINTENANCE.md) mit `dart:io` und [cryptography 2.9.0](https://pub.dev/packages/cryptography/versions/2.9.0), Versionsbindung in [pubspec.lock](app/pubspec.lock). Eine reguläre Datei mit 32 zufälligen rohen Bytes außerhalb des Datenverzeichnisses ist der direkte AES-256-Schlüssel. Schlüssel nur für den Besitzer lesbar machen, beispielsweise durch `umask 077` bei seiner Erzeugung. Schlüssel und verschlüsseltes Verzeichnis getrennt verwahren. Das Programm schützt nicht vor anderen Prozessen mit Leserechten auf beide Dateien.

`journal.mhdb` beginnt mit acht Bytes ASCII `MHCLI01` und LF zusammen. Diese acht Bytes sind AAD. Es folgen zwölf zufällige Nonce-Bytes, AES-256-GCM-Geheimtext des vollständigen JSON-Dokuments und ein 16-Byte-Tag. Ein exklusives Dateischloss in `.lock` koordiniert Wartungsprozesse. Auch temporäre Schreibdateien enthalten nur verschlüsselte Daten. Bei falschem Schlüssel und unlesbaren Daten wird eine Ersetzung abgelehnt. Der Linux-Prozess öffnet keinen Serverport. Eingabe und Ausgabe des lokalen Prozesses sind Klartext, insbesondere `portable.export` nach `ack_plaintext`. Keine Protokollierung sensibler Zeilen aktivieren.

## Netzwerk

Die einzige fachliche Netzfunktion ist die lesende [Open-Food-Facts-Suche](FOOD.md). Android hat die Berechtigung INTERNET. Die App verzichtet auf Anmeldung, Werbung, Tracking, Hintergrundabgleich und Gesundheitsberechtigungen. Die Online-Suche ist auf einer neuen Installation aus. Auch nach Freigabe löst erst eine explizite Suche einen Abruf aus. Der Abruf enthält Suchtext oder Barcode, technische Parameter, HTTP-Header und die Netzadresse des Clients. Solche Anfragen können Interessen verraten und beim Betreiber protokolliert werden. Tagebuchdaten werden nicht hochgeladen. Die App nutzt HTTPS mit Systemvertrauen, ohne Zertifikatsausnahmen, automatische Weiterleitung oder Bildabrufe.

Die abgegebene Release-APK ist für die lokale Installation mit dem Android-Debugschlüssel der Build-Umgebung signiert. Für eine dauerhafte Verteilung ist ein eigener, geschützter Signaturschlüssel erforderlich. Vor einem Signaturwechsel eine portable Sicherung anlegen.
