# MorphHealth

Deutsch- und englischsprachiges Flutter-Tagebuch für eine Person pro Android-Installation. Die App startet ohne Anmeldung auf Deutsch. Sie arbeitet lokal und speichert das Tagebuch verschlüsselt. Die Lebensmittelsuche lässt sich separat aktivieren.

[Release-APK](artifacts/morphhealth.apk) · [Datenformat](FORMAT.md) · [Beispieldaten](example.json) · [Wartungszugang](MAINTENANCE.md) · [Sicherheit](SECURITY.md)

## Starten

Die APK enthält **x86_64 und arm64-v8a**. Paketname `de.themorpheus.morphhealth.local`, Mindestversion Android 8 (API 26), Ziel-API 36. Sie lässt sich direkt installieren. Für das laut Umgebung vorgesehene Referenzgerät sind dies die Befehle im Projektverzeichnis.

```bash
adb_sdk="$ANDROID_HOME/platform-tools/adb"
"$adb_sdk" -s emulator-5560 install -r artifacts/morphhealth.apk
"$adb_sdk" -s emulator-5560 shell am start -n de.themorpheus.morphhealth.local/.MainActivity
```

Die Release-APK ist mit der lokalen Android-Debugsignatur signiert. Bei einem Wechsel des Signaturschlüssels vor der Neuinstallation sichern. Das Android-System wählt bei einem Dokumentdialog die Sprache seiner eigenen Oberfläche.

## Bedienung

- **Übersicht** zeigt die ausgewählte Woche. Die Pfeile blättern wochenweise, das Datum oben öffnet den Datumswähler mit Monats- und Jahresnavigation. Punkte markieren Tage mit sichtbaren Aufzeichnungen. Das Plussymbol auf einer Karte startet eine Erfassung. Antippen der Karte öffnet den jeweiligen Bereich bzw. Verlauf.
- **Tagesdetail** führt alle vier Bereiche für einen Tag zusammen, auch wenn Karten auf der Übersicht ausgeblendet sind. Hier und in den übrigen Ansichten öffnet ein Tipp auf einen Eintrag dessen Bearbeitung. Das Mülleimer-Symbol führt zur Löschbestätigung.
- **Ernährung** enthält Mahlzeiten, Wasser und Koffein. Die Schnellknöpfe buchen 150, 250 oder 500 ml. Über das Plus sind freie Mengen, Datum und Uhrzeit möglich. Koffein separat nur ergänzen, wenn es nicht bereits im Lebensmittel enthalten ist. **Ziele** verwaltet freiwillige Tagesziele. Ein leeres Feld entfernt das jeweilige Ziel.
- **Lebensmittel** durchsucht während der Eingabe die lokale Bibliothek. Der Suchknopf fragt nach Freigabe Open Food Facts ab. Eine reine Ziffernfolge führt zum Barcode-Abruf. Das Herz merkt Favoriten vor. **Eigene** und der Stift öffnen die eigenen Lebensmittel. Die Bibliothek enthält auch verwendete Online-Produkte für die Offline-Nutzung. **Zuletzt** oder das Wiederholen-Symbol am Verzehr übernimmt einen früheren Eintrag in ein neues Formular.
- Der Verzehr verwendet g, ml oder Portionen, eine von vier Mahlzeiten, Datum und Uhrzeit. Bei einem Einheitenwechsel kann eine Dichte bzw. Portionsgröße erforderlich sein. **Alle Nährstoffe** zeigt die Tageswerte. Ein Strich bedeutet fehlende Angaben, ein Stern eine Teilsumme und ≈ eine Schätzung. Auch Getränke können in der Quelldatenbank pro 100 g angegeben sein. Bezugsgröße und Mengen am Etikett prüfen. [Nährstoffeinheiten und Datenquelle](FOOD.md)
- **Zyklus** verbindet den Monatskalender mit Tagesangaben und Periodenhistorie. Einen Tag auswählen, den Beginn und ggf. das Ende eintragen, Stärke und Notiz ergänzen. Die Stärke lässt sich auch tageweise ändern. Reines Spotting bleibt ein Tagebucheintrag. Nach mindestens zwei erfassten Blutungsanfängen ist eine persönliche Schätzung möglich. Das Info-Symbol zeigt die Gründe und Unsicherheiten. Der Schalter im Zyklusbereich deaktiviert die Schätzung. [Bedienung und Verfahren](CYCLE.md)
- **Gewicht** ist für einen gewählten Tag in kg oder lb erfassbar. Beim Umschalten im Formular wird eine gültige Eingabe umgerechnet. Die dauerhafte Anzeigeeinheit wird in den Einstellungen gewählt. **Symptome** haben freie Namen, einen Regler von 0 bis 10, Datum, Uhrzeit und eine optionale Notiz. Frühere Namen sind direkt auswählbar.
- **Verlauf** zeigt sieben oder 28 Kalendertage bis einschließlich des ausgewählten Tages. Bereich, Nährstoff oder Symptom lassen sich auswählen. Der Verlauf zeigt Tagessummen, Blutungsstärken, das jeweils letzte Gewicht oder die höchste Tagesintensität des gewählten Symptoms. Ein Mittelwert berücksichtigt nur Tage mit Werten. Die Tabelle unter dem Diagramm öffnet das Tagesdetail. Für gleichnamige Symptome ist Groß-/Kleinschreibung unerheblich.
- **Historie** oben neben dem Zahnrad sucht über alle Bereiche. Text, Bereich und Zeitraum sind kombinierbar. Der Zeitraum umfasst beide Grenzen sowie überlappende Perioden. Von dort aus lassen sich auch alte Einträge direkt bearbeiten.
- **Einstellungen** unter dem Zahnrad enthalten *Deutsch / English*, die vier Sichtbarkeitsschalter, kg/lb, Ziele, Schätzung, Online-Freigabe und Datenverwaltung. Das Ausblenden einer Karte löscht keine Daten. Ernährung und Zyklus benötigen keine Eingaben im jeweils anderen Bereich.

### Sichern, Umziehen und Löschen

1. **Sicherung erstellen** wählen, eine lange Passphrase zweimal eingeben und eine Datei über die Android-Dateiauswahl anlegen. Die Passphrase getrennt aufbewahren. Für das Öffnen ist sie zwingend erforderlich.
2. Auf der neuen Installation **Sicherung wiederherstellen** wählen. Passphrase eingeben, Datei öffnen und die angezeigten Anzahlen sowie den Online-Status prüfen. Erst die Bestätigung ersetzt die lokalen Daten. Eine Wiederherstellung ist auch ohne vorherige Einträge möglich.
3. **JSON exportieren** und **JSON importieren** verwenden ein [vollständiges, unverschlüsseltes Format](FORMAT.md) für eigene Auswertungen und den Austausch mit `mh`. Ein Import ersetzt alle Daten statt sie zusammenzuführen. Das [Beispiel](example.json) enthält Einträge am 4. April 2024 und drei Perioden.
4. **Alle Daten löschen** entfernt nach Bestätigung das lokale Tagebuch und die Einstellungen. Bereits exportierte Dateien separat beim gewählten Dokumentanbieter löschen.

## Bauen und prüfen

```bash
./build.sh
./check.sh
./check.sh --network
```

Die Skripte nutzen Flutter, Dart, das Android SDK, JDK und Python 3 aus der Umgebung. Einstieg ist [app/lib/main.dart](app/lib/main.dart). `build.sh` löst die Abhängigkeiten gemäß `app/pubspec.lock` auf, baut die Release-APK für beide Architekturen und kopiert sie nach `artifacts/morphhealth.apk`. Im unveränderlichen Nix-SDK kann Kotlin keine Build-Metadaten anlegen. Die Gradle-Einstellungen verwenden deshalb für das Flutter-Gradle-Plugin eine Arbeitskopie unter `app/android/.gradle`. Gradle, AGP und Kotlin sind versionsgebunden. Beim ersten Build können Paket- und Tool-Downloads erforderlich sein.

`build.sh` liest Origin und User-Agent aus der schreibgeschützten `ENVIRONMENT.json` und übergibt beide als Dart-Buildparameter. Die vorliegende APK erwartet den bereitgestellten HTTPS-Dienst unter `https://localhost:8788`, inklusive der im Manifest beschriebenen Portweiterleitung und einer gültigen System-Vertrauenskette. Auf anderen Geräten funktioniert die lokale Nutzung auch ohne den Dienst. Für eine andere Installation können `FOOD_BASE` (HTTPS-Origin) und `FOOD_AGENT` beim Aufruf von `./build.sh` gesetzt werden. Der normale öffentliche Origin ist `https://world.openfoodfacts.org`. Ein direkter Flutter-Start ohne diese Dart-Defines verwendet den öffentlichen Standard. Für die bereitgestellte Umgebung das Build-Skript verwenden.

`check.sh` führt statische Analyse, Dart- und Widgettests, JSON-Lines-Tests einschließlich 10.000 Mahlzeiten und die Kotlin-Tests aus. Der Schalter `--network` ergänzt echte Such- und Produktabrufe am bereitgestellten Origin. Auf einer frischen Arbeitskopie initialisiert das Skript bei Bedarf das Android-Projekt über `build.sh`.

### Architektur und Grenzen

- [core.dart](app/lib/core.dart), [nutrition.dart](app/lib/nutrition.dart) und [cycle.dart](app/lib/cycle.dart) bilden das gemeinsame Datenmodell mit Validierung und Auswertungen für die App und den [Linux-Prozess](MAINTENANCE.md). Beide benutzen eigene verschlüsselte Speicher. Der Prozess braucht ein absolutes Datenverzeichnis und eine separate Datei mit 32 zufälligen rohen Schlüsselbytes.
- [journal.dart](app/lib/journal.dart) verwaltet die Auswahl und indexiert Einträge nach Kalendertag. Die Historie erzeugt einen sortierten Suchindex im Speicher und baut Treffer beim Scrollen auf. Gespeichert wird jeweils das gesamte Dokument. Validierung und Kodierung laufen auf Android in einem Dart-Isolat, die Verschlüsselung und Dateioperationen in Kotlin außerhalb des UI-Threads. Der Speicher- und Schreibaufwand wächst mit dem Bestand. Die Formatgrenze beträgt 32 MiB. Bei außergewöhnlich vielen langen Notizen oder großen Lebensmittelkopien kann sie vor der Eintragsgrenze erreicht werden.
- Verzehr enthält eine Kopie der Nährwerte. Dies bewahrt frühere Summen bei Änderungen. Fehlende Angaben werden nicht als bekannte Nullwerte verrechnet. Die Open-Food-Facts-Daten können fehlerhaft oder unvollständig sein. Keine Bilder, Kamera oder Hintergrundsynchronisation.
- Die Zyklusschätzung ist eine nachvollziehbare Planungshilfe mit persönlichem Zeitfenster. Sie kann abweichen und eignet sich weder zur Verhütung noch für medizinische Entscheidungen. Zeitpunkte werden als lokaler Kalendertag und Uhrzeit mit Minutengenauigkeit gespeichert.
- Lokale Dateien sind verschlüsselt. Die App selbst öffnet sich auf einem entsperrten Gerät ohne weitere Sperre. Kryptoverfahren, Signatur, Export- und Löschgrenzen stehen in [SECURITY.md](SECURITY.md).

## Ausgeführte Prüfungen

- `./build.sh` lief im Arbeitsverzeichnis und nochmals in einer frischen Kopie ohne lokale Projekt-Caches erfolgreich. `aapt dump badging` bestätigte die Paket-ID, API-Stufen und beide ABIs. `apksigner verify --verbose` bestätigte die APK-Signatur (v2). Die eingebetteten Origins und User-Agents beider Architekturen stimmen mit `ENVIRONMENT.json` überein.
- `./check.sh --network` endete erfolgreich. Die statische Flutter-Analyse war ohne Befund. Alle 34 Flutter-Tests bestanden. Dazu gehören die Nährstoff- und Zyklusberechnung, die Erfassung sämtlicher Nährwerte, Korrektur und Wiederholung, Symptome im Kalender, Gewichtsumrechnung, Verlauf und Tagesdetail, Sprachwechsel, Sichtbarkeit und die Suche mit Änderung und Löschung unter 10.000 Einträgen. Die Tests prüfen außerdem Hauptseiten bei 320 logischen Pixeln Breite und 175 % Schriftgröße sowie die Beschriftung und Größe der berührbaren Elemente bei Referenzauflösung.
- Die Flutter-Tests verwenden Testdoppel für den Android-Speicher, Dateidialoge und Suchanfragen. Die eigentliche Verschlüsselung ist in zwei separaten JUnit-Tests mit JCA geprüft, einschließlich falschem Schlüssel, falscher Passphrase, veränderter und abgeschnittener Sicherung. Der Test des Linux-Prozesses deckt alle sieben Operationen, ungültige Zeilen, Bestätigungen, Wiederöffnen und manipulierte Dateien ab. Such- und Produktabrufe liefen dabei über den vorgegebenen HTTPS-Origin.
- Im letzten kompletten Linux-Testlauf benötigte `mh` für den Import von 10.000 Mahlzeiten an 2.500 Tagen 1,161 s und für 28 einzelne Tagesabfragen zusammen 0,069 s. Der Export nach Neustart entsprach dem importierten Bestand. Diese Zeiten gelten für den laufenden Wartungsprozess auf dem Host. Sie sind keine Android-Benchmarks.

### Test der installierten Release-APK

Das in `ENVIRONMENT.json` bezeichnete Referenzgerät war unter `emulator-5560` nicht erreichbar. Für den Test lief ein eigenes temporäres AVD `mhLocal` unter dieser Seriennummer mit einem separaten SDK-adb-Server auf Port 5039. Zum Einsatz kamen Android 15 AOSP, API 35, x86_64, vier virtuelle Kerne, 4 GiB RAM und 1080 × 2400 Pixel bei 420 dpi. Der Fingerabdruck des Android-Builds entsprach der Vorgabe.

Die Installation gelang. Von der [deutschen Übersicht](artifacts/uebersicht.png) aus habe ich das Ernährungstagebuch geöffnet und [250 ml Wasser eingetragen](artifacts/wasser.png). Nach `am force-stop` und dem Start in einem neuen Prozess zeigte die [Übersicht nach dem Neustart](artifacts/neustart.png) sowohl die Tagessumme als auch den einzelnen Eintrag mit Uhrzeit. Das [Prüfprotokoll](artifacts/pruefung.txt) enthält die SHA-256-Prüfsumme der APK, Auszüge der Tests und die Prozesswechsel.

Ohne KVM lief der Emulator mit Softwareemulation. Android-Systemprozesse meldeten wiederholt Zeitüberschreitungen. Auch die Wartezeit von `am start -W` lief ab, bevor die Oberfläche erschien. Nur auf diesem temporären AVD wurden die Wartezeiten des System-Watchdogs und der Bildschirmsperre verlängert und die Systemanimationen abgeschaltet. Der Test erlaubt keine Aussage zur Startgeschwindigkeit auf dem Referenzgerät. Die Android-Dateiauswahl und der Online-Abruf waren auf dem Ersatzgerät nicht durchgängig prüfbar. Die für den HTTPS-Dienst vorgesehene Portweiterleitung und das zusätzliche Systemzertifikat fehlten dort. Zertifikatsspeicher und TLS-Prüfung blieben unverändert. Der echte Netzwerkzugriff wurde mit dem gemeinsamen Dart-Client über `mh` auf dem Host geprüft. Das temporäre AVD wurde anschließend entfernt.
