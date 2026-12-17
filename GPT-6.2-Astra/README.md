# MorphHealth

MorphHealth ist ein lokales, zweisprachiges Gesundheitsjournal für eine Person. Die App startet auf Deutsch mit einem leeren Tagebuch. Alle vier Bereiche funktionieren offline. Für die freiwillige Produktsuche liest die App Daten von Open Food Facts.

## Installieren und starten

Die fertige APK liegt unter [artifacts/morphhealth.apk](artifacts/morphhealth.apk). Sie enthält Flutter-Releasecode für x86_64 und arm64-v8a und unterstützt Android ab API 26. Auf dem bereitgestellten Referenzgerät funktionieren Installation und Start vom Projektordner aus mit diesen Befehlen.

```bash
adb_ref=$(python3 -c 'import json; print(json.load(open("ENVIRONMENT.json"))["toolchain"]["adb_path"])')
"$adb_ref" -s emulator-5560 install -r artifacts/morphhealth.apk
"$adb_ref" -s emulator-5560 shell am start -n de.themorpheus.morphhealth.local/.MainActivity
```

Die signierte APK umfasst 39.388.832 Bytes. Ihr SHA-256-Prüfwert lautet `537aacff5258dda692f9a452f858f29f93bb1bb7da852592ce03c1e8937081dc`.

## Das Journal bedienen

- **Tagesauswahl.** Im Journal einen Wochentag antippen. Das Kalendersymbol öffnet die freie Datumsauswahl, einschließlich früherer Monate und Jahre. „Eintrag erfassen“ legt einen Eintrag am ausgewählten Tag an. „Gemeinsames Tagesdetail“ zeigt alle vier Bereiche zusammen, einschließlich Wasser, Koffein und an diesem Tag andauernder Blutungen. Antippen eines Eintrags öffnet den Editor.
- **Übersicht und Sprache.** Das Reglersymbol bei „Meine Bereiche“ steuert die vier Karten. Das Zahnrad oben öffnet Sprache, Online-Einstellung und Dateiverwaltung. Das Ausblenden einer Karte betrifft nur die Übersicht. Auch bei ausgeschalteter Zyklusplanung können Perioden und Symptome erfasst werden.
- **Ernährung.** „Essen eintragen“ öffnet die lokale Sammlung, Favoriten und bereits protokollierte Mahlzeiten. Ein eigenes Lebensmittel hat einen Namen, eine Basis von 100 g oder 100 ml, optional eine Portionsgröße und frei erfassbare Nährwerte. Im Lebensmitteleditor lassen sich die Gruppen für Vitamine und Mineralstoffe öffnen. Zum Protokollieren Menge, Mahlzeit, Datum und Uhrzeit wählen. Über den bestehenden Verzehr lassen sich auch das Lebensmittel austauschen und der Eintrag löschen. Die Tagesbilanz führt zu allen Nährstoffen. Das Flaggensymbol öffnet die freiwilligen Tagesziele. Unter „Wasser & Koffein“ gibt es Mengenfelder und Wassertasten für 150, 250 und 500 ml.
- **Open Food Facts.** Unter „Essen eintragen“ zur Online-Suche wechseln und diese aktivieren. Einen Produktnamen oder die Ziffern des Barcodes eingeben und die Suche auslösen. Der Stern speichert ein Lebensmittel als lokalen Favoriten. Bereits erfasste Mahlzeiten lassen sich auch offline wiederholen. Die Online-Suche kann in den Einstellungen wieder ausgeschaltet werden.
- **Zyklus.** Einen Kalendertag auswählen und Beginn, Ende, Stärke und Notiz erfassen. Bei laufenden Blutungen kann das Ende offenbleiben. Im Tageskontext lassen sich Blutungen und Symptome öffnen, ändern oder ergänzen. Die Periodenhistorie erschließt ältere Aufzeichnungen. „Planung anzeigen“ schaltet die persönliche Einschätzung ein und aus.
- **Gewicht und Symptome.** Pro Datum ist ein Gewicht möglich. Die Eingabe akzeptiert kg oder lb. Beim Wechsel der Anzeigeeinheit wird der gespeicherte Wert umgerechnet. Symptome können am selben Tag mehrfach erfasst werden. Jeder Eintrag erhält einen Namen, eine Intensität zwischen 0 und 10 und optional eine Notiz. Im Symptomverlauf lässt sich der Name auswählen.
- **Verlauf und Historie.** „Verlauf“ zeigt sieben oder 28 Tage bis zum ausgewählten Datum. Messgröße und Zeitfenster sind wählbar. Die Tagesliste unter dem Diagramm führt zum jeweiligen Tagesdetail. In der Historie lassen sich Freitext, Bereich und Datumsbereich kombinieren. Einen Treffer antippen, um ihn zu bearbeiten.

## Fachliche Entscheidungen

Verzehreinträge enthalten einen Schnappschuss des Lebensmittels. Eine Änderung am eigenen Lebensmittel gilt für künftige Einträge. Portionswerte beziehen sich auf eine explizite Größe in der gewählten Basis. Die App schätzt keine Dichte zur Umrechnung zwischen Gramm und Millilitern. Fehlende Nährwerte bleiben in den Details erkennbar. Bei teilweise erfassten Nährstoffen summiert die App die bekannten Beiträge. Koffein aus Lebensmitteln und separat erfasstes Koffein fließen in denselben Tageswert ein.

Die Periodenplanung vergleicht tatsächliche Beginne bis zum gewählten Betrachtungstag. Ab zwei Perioden errechnet sie den nächsten geschätzten Beginn aus dem Median der letzten bis zu sechs Startabstände. Kürzester und längster beobachteter Abstand begrenzen das angezeigte Fenster. Spotting bleibt im Kalender und in der Historie sichtbar und zählt bei der Berechnung als eigener Aufzeichnungstyp. Ein verstrichenes Schätzfenster bleibt als solches erkennbar. Unregelmäßige oder ausgelassene Aufzeichnungen können das Fenster stark verbreitern. Es ist eine Planungshilfe ohne medizinische Aussage. Die Blutungsstärke gilt für den erfassten Zeitraum.

## Sichern, übertragen und löschen

Die Einstellungen bieten eine vollständige JSON-Ausgabe und -Übernahme sowie eine passphrasengeschützte Sicherung und Wiederherstellung. Androids Dateidialog bestimmt jeweils Quelle oder Ziel. Für den Wechsel auf eine frische Installation die Sicherungsdatei und ihre Passphrase aufbewahren. Beim Import zeigt die App die Zahl geprüfter Datensätze und fragt vor dem Ersetzen nach. „Lokale Daten löschen“ entfernt auch Einstellungen, Ziele und Favoriten. Selbst gespeicherte externe Dateien können im jeweiligen Dokumentanbieter gelöscht werden.

Das JSON-Dokument in Version 1 enthält Einstellungen, Lebensmittel, Verzehr, Getränke, Perioden, Gewicht und Symptome. Ein importierbares Beispiel, sämtliche Fachfelder und Einheiten und die Operationen des lokalen JSON-Lines-Prozesses sind dokumentiert. Der Export ist lesbarer Klartext. Gerätebestand und Passphrasensicherungen verwenden authentifizierte Verschlüsselung. [Datenformat und Wartungszugang](PORTABLE.md) · [Verschlüsselung und Schutzgrenzen](SECURITY.md)

## Bauen und prüfen

Vom Projektordner aus werden die installierte Flutter-/Dart- und Android-Toolchain und die gesperrten Paketversionen verwendet. Beim ersten Build werden Gradle- und Pub-Abhängigkeiten heruntergeladen. Ein neuer Build verwendet die lokale Android-Entwicklungssignatur. Für Updates über unterschiedliche Buildrechner hinweg ist ein gemeinsamer Signierschlüssel erforderlich.

```bash
./build.sh
./check.sh
./check.sh --with-food
```

`build.sh` erzeugt die Konfiguration für den Food-Client aus den zwei Lebensmittelwerten in ENVIRONMENT.json und kopiert die APK nach `artifacts/morphhealth.apk`. Der Android-Start lädt diese gebündelte Konfiguration auch bei einem direkten Flutter-Start. Andere HTTPS-Origins lassen sich beim Build mit `FOOD_BASE` und `FOOD_AGENT` konfigurieren. Der Benchmark nutzt den bereitgestellten Origin samt eingerichtetem ADB-Reverse und Systemzertifikatsvertrauen. Für eine eigene Produktinstallation ist `https://world.openfoodfacts.org` der reguläre Origin. Die Implementierung verwendet eine explizite, seitenweise Namenssuche und einen separaten v3.6-Produktabruf. Produktdaten stammen aus Open Food Facts unter ODbL. Ihre Vollständigkeit hängt vom Produkt ab. [Offizieller API-Vertrag](https://openfoodfacts.github.io/openfoodfacts-server/api/)

`check.sh` führt statische Analyse, Dart-/Flutter-Tests und den mehrprozessigen Wartungstest aus. Mit `--with-food` testet es zusätzlich einen echten Such- und Barcodeabruf am konfigurierten Endpunkt. Die UI liegt unter `app/lib`. Tagesberechnung, Zyklusprognose, Importvalidierung und Lebensmittelclient in `app/lib/core` werden von Android und `mh` gemeinsam verwendet. Nur Schlüsselzugang, Dateiauswahl und lokale Ein-/Ausgabe sind plattformspezifisch. Schriften und die Journalillustration liegen im APK. DM Sans und DM Serif Text sind unter der SIL Open Font License eingebunden. [Quellcode](app/lib/main.dart) · [Abhängigkeitssperre](app/pubspec.lock)

## Durchgeführte Prüfungen

- Die Release-APK wurde auf dem AOSP-Emulator mit Android 15, API 35, 1080 × 2400 px und 420 dpi installiert und gestartet. Der erste Start öffnete die leere deutsche Journalansicht.
- Im Android-Ernährungstagebuch wurden 250 ml Wasser erfasst, die Online-Suche aktiviert, der Barcode `5411188112709` abgerufen, das Produkt als Favorit gespeichert und eine Portion mit 100 g protokolliert. Die Bilanz zeigte 14 kcal, 0,5 g Protein, 0 g Kohlenhydrate, 1,1 g Fett und 250 ml Wasser.
- Auf dem Gerät wurde ein Gewicht von 154,3 lb erfasst und als gerundete 70 kg in der Übersicht angezeigt. Ein Symptom mit Intensität 5 erschien am ausgewählten Tag im Zykluskalender. Aus den zwei aufgezeichneten Periodenbeginnen 22. Oktober und 19. November errechnete die App einen Abstand von 28 Tagen und als nächsten geschätzten Beginn den 17. Dezember 2026.
- Über den Android-Dateidialog wurden JSON und eine Passphrasensicherung ausgegeben. Nach dem Zurücksetzen der Testinstallation einschließlich ihres Keystore-Schlüssels wurde die Sicherung eingelesen. Der erneute JSON-Export stimmte über alle Sammlungen und Einstellungen mit dem ursprünglichen Export überein.
- Die statische Analyse war ohne Befund. Alle 30 Dart-/Flutter-Tests bestanden. Sie decken unter anderem Portionen, Mikronährstoffeinheiten, Favoriten, Wiederholung, Korrektur, Löschung, Sprachwechsel, Prognose mit historischem Stichtag, Symptomfilter, kg/lb und 200 % Schriftgröße ab. Ein Flutter-Test durchsucht 10.000 Symptome und öffnet einen einzelnen Treffer im Editor.
- Der Wartungstest importiert 10.000 Mahlzeiten über mehrere Jahre, prüft 30 Tagesabfragen, startet den Prozess neu und prüft die Persistenz. Der vollständige Lauf von `./check.sh --with-food` auf dem Host benötigte 0,318 s für den Import und 0,021 s für die 30 Tagesabfragen. Er prüft auch unzulässige Ersetzungen, Zugriff mit falschem Schlüssel und manipulierte Dateien. Die Tests verwenden eigene Bestände im Projektordner.
- Auf dem Referenzgerät wurden weitere 10.000 Mahlzeiten über 2.500 Tage per Android-Dateidialog importiert (2.719.342 Bytes einschließlich eines Katalogprodukts). Dateiauswahl bis Rückfrage und Bestätigung bis Erfolgsmeldung lagen jeweils unter 2,4 s einschließlich UI-Automatisierung. Die Historie zeigte 10.000 Treffer. Ein einzelner Treffer vom 10. Juli 2021 ließ sich suchen und auf Mittagessen ändern. Nach einem Kaltstart waren die 10.000 Einträge weiterhin verfügbar. Anschließend wurde der Testbestand über „Alle Daten löschen“ entfernt.

Der Referenztest verwendet den x86_64-Emulator. Die APK enthält zusätzlich ARM64-Code. Ein Lauf auf physischer ARM64-Hardware wurde nicht durchgeführt. Lokale Daten werden beim Speichern als vollständiges verschlüsseltes Dokument ersetzt. Für sehr große Bestände begrenzen Gerätespeicher und die Dateigrenze von 128 MiB die Übernahme.
