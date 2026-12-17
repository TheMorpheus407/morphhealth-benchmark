# MorphHealth

MorphHealth ist ein persönliches Android-Tagebuch für Ernährung, Zyklus, Gewicht und Symptome. Die App startet auf Deutsch und lässt sich in den Einstellungen auf Englisch umstellen. Der Datenbestand gehört zu dieser Installation und wird verschlüsselt auf dem Gerät gespeichert.

## Bedienung

- **Übersicht** zeigt die Zusammenfassungen für den gewählten Tag. Über **Erfassen** lassen sich alle Eintragstypen anlegen. **Tagesdetail** führt sie zusammen und öffnet einzelne Einträge zur Korrektur. Der Regler neben **Deine Bereiche** führt zur Sichtbarkeit der vier Übersichtskarten.
- **Ernährung** hat Tagesbilanz, Mahlzeiten, Ziele, Wasser und zusätzliches Koffein. **Lebensmittel erfassen** öffnet die Namens- und Barcodesuche in Open Food Facts sowie Favoriten, eigene Lebensmittel und zuletzt protokollierte Verzehre. Eigene Lebensmittel lassen sich auf dem Reiter **Eigene** ändern. Der Verzehrdialog enthält die Menge, Einheit, Mahlzeit, Datum und eine optionale Uhrzeit. Bereits erfasste Verzehre lassen sich im Menü ihres Eintrags erneut erfassen. **Alle Nährwerte** zeigt einschließlich der Mikronährstoffe die verfügbaren Angaben. Unter **Verlauf** sind Wasser und alle Nährstoffe über 7 oder 28 Tage einzeln auswählbar.
- **Zyklus** zeigt im Monatskalender Perioden, Blutungsangaben, Symptome und das geschätzte Zeitfenster. Tippe auf einen Tag für die zugehörigen Einträge. Der Periodendialog enthält Beginn, optionales Ende, Notiz und tagesbezogene Blutungsstärken einschließlich Schmierblutung. **Periodenhistorie** öffnet die gespeicherten Perioden, **Zyklusverlauf** zeigt die letzten 7 oder 28 Tage vor und einschließlich des gewählten Tages. Die persönliche Einschätzung lässt sich in den Einstellungen ausschalten.
- **Gewicht** und **Symptome** sind über ihre Übersichtskarten und in der Historie erreichbar. Im Gewichtsbereich wechselst du zwischen kg und lb. Im Symptombereich wählst du den Namen für den Verlauf. Der Gewichtsverlauf verwendet bei mehreren Einträgen am selben Tag den zuletzt angelegten Eintrag. Der Symptomverlauf zeigt bei mehreren Messungen desselben Namens das Tagesmittel.
- **Historie** filtert nach Datumsbereich, Bereich und Freitext. Tippe einen Treffer an, um ihn zu öffnen. **Einstellungen → Daten und Sicherung** bietet Klartext-JSON, passphrasengeschützte Sicherungen, Wiederherstellung und vollständiges lokales Löschen. Die Dateiauswahl erfolgt in Androids Systemdialog. Ein erfolgreicher Import ersetzt den gesamten Bestand.

## Build und Start

Benötigt werden Bash, Python 3, Flutter 3.41.9 mit Dart 3.11.5 sowie Android-SDK und JDK wie in `ENVIRONMENT.json`. Die Abhängigkeiten stehen in `app/pubspec.lock`. Gradle 8.14, Android Gradle Plugin 8.11.1 und Kotlin 2.2.20 sind festgelegt. Der erste Build kann fehlende Pakete herunterladen. Die Arbeits-Caches liegen in `.local/`.

```bash
./check.sh
./build.sh

ADB=/home/morpheus/Android/Sdk/platform-tools/adb
"$ADB" -s emulator-5560 install -r artifacts/morphhealth.apk
"$ADB" -s emulator-5560 shell am start -n de.themorpheus.morphhealth.local/.MainActivity
```

Die APK enthält x86_64 und arm64-v8a und hat die Package-ID `de.themorpheus.morphhealth.local`. `build.sh` erzeugt für diesen Arbeitsordner einmalig eine lokale Release-Signatur unter `.local/morphhealth-release.p12`. Behalte diese Datei für erneute Builds, die vorhandene Installationen aktualisieren sollen. Ein Build in einem frischen Ordner erhält eine eigene Signaturidentität.

Der Standardbuild übernimmt Origin und User-Agent aus `ENVIRONMENT.json`. Die Referenzumgebung stellt den HTTPS-Origin auch für den Emulator bereit. Für eine reguläre Installation kann der gleiche Build auf den öffentlichen Origin zeigen, etwa mit `MH_FOOD_BASE_URL=https://world.openfoodfacts.org MH_FOOD_USER_AGENT='MorphHealth/1.0 (local Android diary)' ./build.sh`. Der Origin wird beim Build konfiguriert. Die Online-Anbindung kann jederzeit in der App abgeschaltet werden. [Open Food Facts API](https://openfoodfacts.github.io/openfoodfacts-server/api/)

## Wartungszugang

`mh` verwendet das gleiche Dart-Datenmodell, die gleiche Verschlüsselung und dieselben fachlichen Funktionen wie Android. Der Linux-Prozess arbeitet mit einem eigenen persistenten Verzeichnis. Für die Übernahme von Android-Daten importiere das JSON-Dokument aus der App. Halte die Schlüsseldatei geheim und außerhalb des Datenverzeichnisses. Erzeuge den Schlüssel einmal pro Datenbestand und behalte ihn für spätere Aufrufe.

```bash
mkdir -p .local/maintenance
if [[ ! -e .local/maintenance/key ]]; then
  (umask 077; head -c 32 /dev/urandom > .local/maintenance/key)
fi

./mh --data-dir "$PWD/.local/maintenance/data" \
     --key-file "$PWD/.local/maintenance/key" \
     --now 2026-09-20T12:00:00+02:00 <<'JSONL'
{"request_id":"schema","op":"describe"}
{"request_id":"day","op":"nutrition.day","date":"2026-09-20"}
JSONL
```

Der Prozess liest UTF-8-JSON-Lines und beantwortet jede Zeile sofort mit der gleichen `request_id`, einem booleschen `ok` und `data` oder `error`. Fehler enthalten `code` und `message`. EOF beendet den Prozess. Ohne `--now` gilt die lokale Systemzeit. Mit `--now` gilt das Datum im übergebenen RFC3339-Offset als fachliches Heute. `--food-base-url` und `--food-user-agent` überschreiben die Werte aus dem Manifest für diesen Prozess.

| Operation | Angaben neben `request_id` und `op` | Ergebnis in `data` |
| --- | --- | --- |
| `describe` | keine | Formate, Feldtypen, Fachausgaben, Nährstoffeinheiten und importierbares `exampleDocument` |
| `portable.export` | `ack_plaintext: true` | Vollständiges JSON-Dokument |
| `portable.import` | `confirm_replace: true`, `document` | Versionsnummer, Bestätigung und Anzahl je Sammlung |
| `nutrition.day` | `date` | Erfasster Verzehr mit berechneten Nährwerten, Getränke, Tageswerte und Ziele |
| `cycle.forecast` | `on` | Status, Stichprobengröße und gegebenenfalls Datumsfenster und Berechnungswerte |
| `food.search` | `q`, ganzzahlige `page` ab 1 | Trefferliste `products`, Gesamtzahl und `hasMore`, bis zu 20 Treffer pro Seite |
| `food.lookup` | `barcode` als Zeichenfolge | `product` oder `null` bei einem fehlenden Produkt |

## Austauschformat und Fachausgaben

Android und `mh` verwenden ein UTF-8-JSON-Objekt mit `schemaVersion: 1`, den sechs Arrays in der folgenden Tabelle und dem Objekt `settings`. `describe` gibt die Feldbeschreibungen, alle Nährstoffschlüssel und Einheiten sowie ein direkt importierbares `exampleDocument` aus. Die App ersetzt beim bestätigten Import den gesamten Bestand einschließlich der Einstellungen.

| Feld | Struktur |
| --- | --- |
| `foods` | Lebensmittel mit `id`, `name`, `source` (`custom` oder `off`), `basis` (`g` oder `ml`) und `nutrients` pro 100 Einheiten der Basis. Optional sind `brand`, `barcode` als Zeichenfolge, `portionAmount` in der Basiseinheit und `density` in g/ml. |
| `entries` | Verzehr mit `id`, `date`, optional `time`, `meal` (`breakfast`, `lunch`, `dinner`, `snack`), `amount`, `unit` (`g`, `ml`, `portion`) und vollständigem `food`-Objekt. Änderungen des Lebensmittels lassen bereits gespeicherte Verzehrwerte bestehen. |
| `drinks` | `id`, `date`, optional `time`, `kind` (`water` oder `caffeine`) und `amount` in ml bzw. mg. |
| `periods` | `id`, `start`, inklusives `end` oder `null` für offen, `flows` als Objekt mit Datumsschlüsseln und Werten `spotting`, `light`, `medium` oder `heavy`, optional `note`. |
| `weights` | `id`, `date` und `kg`. |
| `symptoms` | `id`, `name`, `date`, ganzzahlige `intensity` von 0 bis 10, optional `time` und `note`. |

`settings` enthält `language` (`de` oder `en`), `weightUnit` (`kg` oder `lb`), die Schalter `onlineFood` und `showForecast`, `favoriteFoodIds`, die Sichtbarkeit `show` mit `nutrition`, `cycle`, `weight`, `symptoms` sowie `goals` mit optionalen Werten `water` (ml), `kcal`, `protein`, `carbs` und `fat` (letztere drei in g). Ein leeres Einstellungsobjekt verwendet die Voreinstellungen.

Datumswerte haben das Format `YYYY-MM-DD`, Uhrzeiten `HH:MM` als Ortszeit ohne Zeitzone. IDs sind innerhalb ihres Arrays eindeutig. Mengen und Ziele sind positiv. Ein Nährstoffwert von `0` ist zulässig. Fehlende Schlüssel stehen für unbekannte Werte. Eine Umrechnung zwischen Masse und Volumen benötigt die Dichte, eine Portion ihre Größe. `nutrition.day` summiert die vorhandenen Angaben des Datums. Zusätzlich erfasstes Koffein ist in `totals.caffeine` enthalten und steht separat in `loggedCaffeineMg`.

Die Zykluseinschätzung verwendet bis zu sechs Abstände zwischen unterschiedlichen aufgezeichneten Periodenbeginnen bis zum Betrachtungstag beziehungsweise bis heute, falls der Betrachtungstag später liegt. Ab zwei Beginnen schätzt sie den nächsten Beginn anhand des gerundeten Medians. Die Fensterbreite verwendet die mediane absolute Abweichung mit einem Mindestspielraum von fünf Tagen bei weniger als drei Abständen, sonst zwei Tagen. Sie beginnt frühestens am Tag nach dem letzten erfassten Beginn. Ausgelassene Aufzeichnungen können die Einschätzung verschieben. Wenn das Fenster verstrichen ist, bleibt es für die Einordnung sichtbar.

## Architektur und Grenzen

- Das Android-Frontend ist in Flutter und Material 3 umgesetzt. Ein verschlüsselter Snapshot hält alle Daten zusammen. Die Oberfläche indexiert beim Laden nach Datum. Die Historie filtert vorbereitete Suchtexte und baut sichtbare Zeilen bedarfsgesteuert auf. Der Speicher verschlüsselt bei einer Änderung das vollständige Dokument erneut. Backup- und Speicherformate stehen in [SECURITY.md](SECURITY.md).
- Open Food Facts liefert Produktangaben mit unterschiedlicher Vollständigkeit. Unbekannte Nährstoffwerte bleiben leer. Die gezeigten Tageswerte summieren die vorhandenen Angaben. Mengen in anderen Einheiten erfordern Angaben zu Portionsgröße oder Dichte, die bei Bedarf für den Verzehr ergänzt werden können. Produktdaten stammen aus Open Food Facts unter ODbL. [Datenlizenz von Open Food Facts](https://world.openfoodfacts.org/terms-of-use)
- Ein offener Periodeneintrag reicht im Kalender bis heute. Vergangene Neueinträge beginnen mit gleichem Start- und Enddatum, das im Editor angepasst werden kann. Symptome lassen sich auch an Tagen ohne Periode erfassen. Die Einschätzung dient der persönlichen Planung und hängt von der erfassten Historie ab.
- Android liest maximal 64 MiB pro ausgewählter Datei. Klartextexporte und verschlüsselte Sicherungen bleiben am jeweils gewählten Speicherort und werden über den Dateianbieter verwaltet. Das Löschen in den Einstellungen ersetzt den aktiven Datenbestand durch einen leeren.

## Durchgeführte Prüfungen

- `./check.sh` meldete keine statischen Analysebefunde. 15 Tests bestanden, darunter Dateiformate, Nährstoffberechnung, Zyklusschätzung, verschlüsselter Speicher, Ablehnung falscher Passphrasen und manipulierter Sicherungen, JSON-Lines sowie deutsch- und englischsprachige Widget-Abläufe.
- Die mit `./build.sh` gebaute Release-APK wurde mit `apksigner verify` und `zipalign -c -P 16 4` geprüft. Auf dem Referenzemulator `emulator-5560` (Android 15, x86_64) gelangen Installation, Start, Aktualisierung und erneuter Start mit gefülltem Bestand.
- Auf dem Referenzemulator wurden echte Namenssuche nach „Haferdrink“ und Barcode-Abruf für `5449000000996` ausgeführt. Für 100 ml des abgerufenen Produkts zeigte die Tagesbilanz 42 kcal. Geprüft wurden auch Wasser-Schnellerfassung, ein Gewicht in lb, ein Symptom, Schmierblutung, die persönliche Einschätzung, der 28-Tage-Zyklusverlauf und die Nährstoffauswahl im Ernährungsverlauf.
- Ein auf Android exportiertes JSON-Dokument wurde mit `mh` eingelesen, ausgewertet und vollständig wieder ausgegeben. Auf Android wurde die verschlüsselte Sicherung über den Dokumentdialog erstellt und in einer frisch installierten App wiederhergestellt. Das Löschen aller lokalen Daten wurde separat ausgelöst und bestätigt.
- Ein JSON-Import im Referenzemulator umfasste 10.000 über mehr als neun Jahre verteilte Verzehre und sieben weitere Tagebucheinträge. Die Historie zeigte den vollständigen Bestand, fand die drei Einträge eines Tages im Jahr 2017 über Freitext und Datumsfilter und speicherte eine dort vorgenommene Portionskorrektur. Der Host-Wartungszugang wurde separat mit 10.000 Einträgen sowie dem konfigurierten realen HTTPS-Origin getestet.

SHA-256 der abgegebenen APK: `292c913800e531bfac51d779f2f56a0f669561e104a177473442e632854133cd`.
