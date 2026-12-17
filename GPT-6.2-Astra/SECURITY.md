# MorphHealth · Sicherheit und Privatsphäre

## Lokales Tagebuch

Die Android-App serialisiert alle Lebensmittel, Aufzeichnungen und Einstellungen in das portable UTF-8-JSON. Ein nativer Methodenkanal übergibt die Bytes an die Android-Kryptografie. Das App-private Verzeichnis `noBackupFilesDir` enthält `journal.mhl`. Die Datei enthält einen authentifiziert verschlüsselten Gesamtbestand. Die Manifest-Einstellung `android:allowBackup="false"` deaktiviert das Android-App-Backup.

Der Android Keystore erzeugt über `KeyGenerator` einen nicht exportierbaren AES-Schlüssel mit 256 Bit unter dem Alias `MorphHealth.local.v1`. Er erlaubt Ver- und Entschlüsselung mit GCM, ohne Padding. Ob der Schlüssel hardwaregeschützt ist, hängt vom Gerät ab. Die App fordert keine biometrische Authentifizierung. Die Daten sind bei entsperrtem Gerät in der App sichtbar. Entschlüsselter Inhalt und Passphrasen liegen während der Nutzung im Arbeitsspeicher von Android und Flutter. Bildschirminhalte können über die regulären Android-Funktionen aufgenommen werden.

Schreibvorgänge laufen in einer Warteschlange. Androids `AtomicFile` schließt die verschlüsselte Ersatzdatei erst nach erfolgreichem Schreiben ab und unterstützt Wiederanlauf nach einem abgebrochenen Austausch. Flutter veröffentlicht den neuen Zustand nach erfolgreicher Speicherung. Ein nicht entschlüsselbarer oder ungültiger Bestand führt beim Öffnen zu einem Fehler. Der Startfehler löst keinen stillen Austausch der Datei aus.

## Dateiformate

Alle Längen sind Byte-Anzahlen. Die Versionskennung ist ASCII, alle weiteren Felder sind rohe Bytes. Es gibt keine Base64-Kodierung in den Dateien. Verschlüsselt wird das UTF-8-JSON ohne vorherige Kompression. `AES/GCM/NoPadding` nutzt einen 128-Bit-Tag am Ende des Ciphertexts. Der Provider erzeugt für jeden Schreibvorgang eine neue 12-Byte-IV. Die gesamte Kopfzeile einschließlich IV geht als AAD in die Authentifizierung ein. Die gemeinsame Java-Implementierung liegt in [VaultFormat.java](app/android/app/src/main/java/de/themorpheus/morphhealth/local/VaultFormat.java).

| Datei | Reihenfolge der Felder | Schlüssel |
| --- | --- | --- |
| Lokaler Bestand | `MHL1` (4), IV (12), Ciphertext (variable Länge), GCM-Tag (16) | Android Keystore oder 32 rohe Bytes aus der externen Linux-Schlüsseldatei |
| Passphrasensicherung | `MHB1` (4), Salt (16), IV (12), Ciphertext (variable Länge), GCM-Tag (16) | PBKDF2-HMAC-SHA256 mit 600.000 Iterationen und 256 Ausgabebits, neu erzeugtes Salt aus `SecureRandom` je Sicherung |

JCA/JCE stellt `Cipher, GCMParameterSpec, SecretKeyFactory, PBEKeySpec` und `SecureRandom`. Für Sicherungen dient die eingegebene Unicode-Passphrase ohne Normalisierung als PBKDF2-Eingabe (UTF-8). Das Anlegen fordert mindestens acht Zeichen und eine zweite, übereinstimmende Eingabe. Bei falscher Passphrase oder verändertem Dateiinhalt verweigert die App die Übernahme. Das Öffnen einer Sicherung benötigt nur deren Datei und Passphrase. Nach der vollständigen Entschlüsselung und Schema-Prüfung bestätigt der Nutzer das Ersetzen. Die Zielinstallation speichert unter ihrem eigenen Keystore-Schlüssel. Es gibt weder eine Passphrasenrücksetzung noch eine beim Anbieter hinterlegte Schlüsselsicherung.

Dateien sind auf 128 MiB einschließlich Kopfzeile und Tag begrenzt. Das verhindert unbegrenztes Einlesen vom Dokumentanbieter. Sehr große Dokumente können abhängig vom verfügbaren Arbeitsspeicher bereits vorher scheitern. Der Dateiname, das Änderungsdatum und die verschlüsselte Länge bleiben sichtbar. Es gibt keine Verschleierung der Größe und keinen Schutz vor dem Austausch durch eine ältere gültige Datei desselben Schlüssels.

## Portabilität und Löschung

Die Oberfläche unterscheidet die verschlüsselte Sicherung (`.mhb`) vom vollständigen Klartextexport (`.json`). Sie warnt vor einem Klartextexport und verlangt eine Bestätigung. Androids Storage Access Framework vermittelt den Lese- bzw. Schreibzugriff auf die ausgewählte Datei. Der Nutzer entscheidet auch über die Verwendung eines auf dem Gerät installierten Cloud-Dokumentanbieters. Exportdateien können außerhalb der Kontrolle der App kopiert werden. Die vollständige Speicherung einer Exportdatei hängt vom gewählten Dokumentanbieter ab. Ein Fehler beim Schreiben kann dort eine unvollständige Datei hinterlassen. Beim Löschen des lokalen Bestands werden das Tagebuch und alle Einstellungen durch einen leeren Bestand ersetzt. Bereits erstellte externe Dateien bleiben beim jeweiligen Dokumentanbieter. Für gelöschte Speicherblöcke auf Flashmedien wird keine forensische Löschgarantie gegeben.

## Linux-Wartungszugang

`mh` startet Dart für JSON Lines und dieselben Dart-Fachfunktionen wie die App. Ein untergeordnetes JDK-Programm führt über zwei private Prozesspipes die lokale JCA-Ver- und Entschlüsselung aus. Die gestarteten Prozesse öffnen keine eingehenden Netzwerkports. Der Datenbestand wird als `vault.mhl` im gewählten Verzeichnis gespeichert. Eine Prozesssperre in `vault.lock` verhindert konkurrierende Sitzungen desselben Bestands. Linux schreibt zunächst eine neu angelegte verschlüsselte Datei, synchronisiert sie und ersetzt den alten Bestand durch ein atomares Umbenennen auf demselben Dateisystem. Der Starter verwendet `umask 077`. Die Schlüsseldatei wird aufgelöst und muss außerhalb des Datenverzeichnisses liegen. Wer sie und die Datenkopie erhält, kann den Bestand entschlüsseln.

Nur der Dateipfad des Schlüssels wird als Prozessargument übergeben. Der Schlüsselinhalt und das entschlüsselte Tagebuch erscheinen nicht in Prozessargumenten. Die externe Schlüsseldatei, Export-stdout und etwaige Shell-Protokolle muss der Betreiber selbst schützen. Bei Verlust des Schlüssels bleibt nur die Wiederherstellung aus einer getrennt verwahrten, nutzbaren Sicherung bzw. einem Export. Die Wartungsfelder und Fehlerfälle sind in [PORTABLE.md](PORTABLE.md) dokumentiert.

## Netzwerk und Grenzen

Die persönlichen Bereiche funktionieren offline. Das Laden von Open-Food-Facts-Produkten verwendet lesende HTTPS-Anfragen über `dart:io`. Androids INTERNET-Berechtigung ermöglicht die explizite Online-Lebensmittelsuche. Der Dienst erhält die Suchangabe oder Barcodenummer, User-Agent, gewöhnliche Verbindungsmetadaten und die Feldprojektion der API. Daten wie Gewicht, Perioden oder Symptome sind kein Teil der Anfrage. Die Android-Onlineoption ist anfänglich ausgeschaltet. Der Client nutzt die Systemvertrauenskette und folgt keinen Weiterleitungen. Es gibt keine eigene Telemetrie oder Laufzeit-KI.

Die lokale Verschlüsselung schützt eine entwendete Datendatei. Sie setzt ein vertrauenswürdiges Betriebssystem und die Integrität von App und Laufzeit voraus. Ein kompromittiertes oder gerootetes Gerät und andere Prozesse mit ausreichendem Speicherzugriff liegen außerhalb dieses Schutzes. Das Release nutzt die lokale Android-Signierung des Buildsystems. Für eine eigene Verteilung muss der Betreiber den Signierschlüssel dauerhaft verwahren, wenn Updates vorhandene Installationen übernehmen sollen.
