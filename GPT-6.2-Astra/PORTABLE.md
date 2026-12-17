# MorphHealth · Datenformat und Wartungszugang

## Aufruf

```bash
mkdir -p "$PWD/mein-journal"
(set -o noclobber && umask 077 && head -c 32 /dev/urandom > "$PWD/mein-journal.key")
./mh --data-dir "$PWD/mein-journal" --key-file "$PWD/mein-journal.key"
```

Erzeuge die Schlüsseldatei einmal für einen neuen Bestand. Bei einer vorhandenen Schlüsseldatei bricht die zweite Zeile ab. Für einen bestehenden Bestand verwende den bereits erzeugten Schlüssel. Beide Pfade müssen absolut sein. Die Datei enthält genau 32 zufällige Rohbytes, weder Hex- noch Base64-Text. Sie liegt außerhalb des Datenverzeichnisses. Verzeichnis und Schlüssel gehören dem lokalen Nutzer. Der Starter benötigt Bash, flock, Dart, javac und java (JDK 17 oder neuer). Er kompiliert den kleinen JCA-Helfer bei Bedarf unter `.work/mh-classes`. Eine separate Datenbankinstanz oder ein Netzwerkdienst ist nicht erforderlich.

Der Prozess verwendet unter Linux einen eigenen persistenten Arbeitsbestand. Android und `mh` tauschen das identische portable JSON aus. Schema, Importvalidierung, Nährwertberechnung, Zyklusschätzung und Open-Food-Facts-Client sind gemeinsamer Dart-Code. Der Android-Schlüssel bleibt an die Installation gebunden.

`--now 2026-06-21T12:00:00+02:00` setzt die in `describe.now` ausgegebene fachliche Uhr. Ohne Argument verwendet der Prozess die aktuelle Systemzeit. Für `nutrition.day` und `cycle.forecast` bestimmt das explizit angefragte Kalenderdatum den Betrachtungstag. `--food-base-url` akzeptiert einen HTTPS-Origin, `--food-user-agent` einen HTTP-User-Agent. Ohne Überschreibung gelten die Werte aus ENVIRONMENT.json. Eine explizite `food.*`-Anfrage des Wartungsnutzers löst einen Onlineabruf aus. Die Einstellung `online` steuert die Android-Oberfläche.

## JSON Lines

Sende ein UTF-8-JSON-Objekt pro Zeile. Beispiel für drei aufeinanderfolgende Anfragen:

```jsonl
{"request_id":"schema","op":"describe"}
{"request_id":2,"op":"nutrition.day","date":"2026-06-21"}
{"request_id":3,"op":"portable.export","ack_plaintext":true}
```

Jede Antwort ist eine sofort geflushte Zeile mit identischer `request_id`. Erfolg liefert `{"request_id":2,"ok":true,"data":…}`, ein Fehler `{"request_id":2,"ok":false,"error":{"code":"invalid_request","message":"…"}}`. Fehlerhafte JSON-Zeilen erhalten `request_id:null`. Danach kann der Client weitere Anfragen senden. EOF beendet den Prozess. Startfehler wie ein falscher Schlüssel beenden ihn mit Exitcode 2 und einer Nachricht auf stderr. Die Ausgabe von `portable.export` und eventuelle Protokolle der aufrufenden Shell können sensible Angaben enthalten.

| Operation | Parameter | Ergebnis in `data` |
| --- | --- | --- |
| `describe` | keine | `protocol, now, transport, operations, document, nutrient_units, encryption, example_document`. Das Beispiel ist direkt importierbar. |
| `portable.export` | `ack_plaintext:true` | Vollständiges Dokument einschließlich der Einstellungen. |
| `portable.import` | `confirm_replace:true, document:{…}` | Erst nach Schema- und Inhaltsprüfung wird der gesamte Bestand ersetzt. `{replaced:true,counts:{foods,meals,drinks,periods,weights,symptoms}}` mit Anzahlen pro Sammlung. |
| `nutrition.day` | `date` als YYYY-MM-DD | `{date,totals,knownCounts,meals,drinks}`. Mahlzeiten enthalten zusätzlich `values` für die tatsächliche Menge. Einträge sind nach Uhrzeit sortiert. `totals.water` in ml, `totals.caffeine` einschließlich zusätzlichem Koffein in mg. `knownCounts` zählt pro Nährstoff die auswertbaren Mahlzeiten. Teilweise bekannte Summen enthalten deren bekannte Beiträge. Bei vorhandenen Mahlzeiten und ganz fehlenden Angaben ist der Nährstoffwert null, sofern kein zusätzlicher Beitrag vorliegt. Ein Tag ohne Einträge ergibt Nullen. |
| `cycle.forecast` | `on` als YYYY-MM-DD | `on, status, last_start, intervals_days, median_days, expected_start, range_start, range_end`. Datumsfelder sind YYYY-MM-DD oder null, `intervals_days` eine Liste ganzer Tage, `median_days` eine ganze Zahl oder null. `disabled` steht für Tagebuchmodus, `insufficient_history` für fehlende Startabstände, `estimated` für eine Schätzung, `past_window` für ein bereits verstrichenes Fenster. Bei `outside_calendar` überschreitet der berechnete Zeitraum den darstellbaren Kalender bis Jahr 9999. Datumswerte der Prognose sind dann null, Intervalle und Median bleiben verfügbar. |
| `food.search` | `q` als Text (1–300 Zeichen), `page` als Ganzzahl ab 1 | `{products:[Lebensmittel,…],count,page,page_size:20}` |
| `food.lookup` | `barcode` als Zeichenfolge mit 4–32 Ziffern | Normalisiertes Lebensmittelobjekt oder null für einen fehlenden Artikel. Führende Nullen bleiben erhalten. |

## Portables Dokument v1

Das Beispiel bildet einen vollständigen, leeren und importierbaren Bestand ab.

```json
{
  "format": "morphhealth",
  "version": 1,
  "settings": {
    "language": "de",
    "online": false,
    "goals": {},
    "visible": {"nutrition": true, "cycle": true, "weight": true, "symptoms": true},
    "forecastEnabled": true,
    "weightUnit": "kg"
  },
  "foods": [],
  "meals": [],
  "drinks": [],
  "periods": [],
  "weights": [],
  "symptoms": []
}
```

Alle sechs Sammlungen sind Arrays. Jeder Eintrag hat eine nichtleere, innerhalb seiner Sammlung eindeutige Zeichenfolge `id`. `date` bezeichnet ein gültiges gregorianisches Kalenderdatum im Format YYYY-MM-DD, `time` eine lokale 24-Stunden-Uhrzeit im Format HH:mm. Beide behalten beim Übertragen ihren lokalen Kalendertag. Optionale Notizen sind Zeichenfolgen. Zahlen stehen ohne Tausendertrennung mit Dezimalpunkt im JSON. Nährwertangaben liegen zwischen 0 und 10¹². Mengen, Ziele und Portionen müssen größer als Null sein und dürfen 10¹² nicht überschreiten.

| Sammlung | Inhalt |
| --- | --- |
| `foods` | `id,name,source,baseUnit,nutrients`. `source` ist `custom` oder `off`, `baseUnit` ist `g` oder `ml`. Alle Nährwerte gelten pro 100 dieser Basiseinheiten. Optionale Felder sind `portion` (Gramm oder Milliliter pro Portion), `brand` und `barcode` als Text sowie `favorite` als Boolean. |
| `meals` | `id,date,time,meal,amount,unit,food`. `meal` ist `breakfast,lunch,dinner` oder `snack`. `unit` entspricht `food.baseUnit` oder ist `portion` bei vorhandenem Portionsgewicht/-volumen. `food` ist eine vollständige Momentaufnahme eines Lebensmittelobjekts. Historische Mahlzeiten lassen sich unabhängig von späteren Änderungen am Lebensmittel berechnen. |
| `drinks` | `id,date,time,kind,amount`. `water` in ml und `caffeine` in mg. |
| `periods` | `id,date,end,flow` und optional `note`. `date` ist Beginn, `end` der letzte Tag einschließlich oder null für einen offenen Zeitraum. `flow` ist `spotting,light,medium` oder `heavy`. Überlappende Zeiträume werden zurückgewiesen. |
| `weights` | `id,date,kg`. Positives Gewicht in kg, höchstens ein Eintrag pro Datum. Die Anzeige-/Eingabeeinheit `weightUnit` ist `kg` oder `lb`. |
| `symptoms` | `id,date,time,name,intensity` und optional `note`. Der Name ist ein nichtleerer Text, die Intensität eine ganze Zahl von 0 bis 10. |

`settings.language` akzeptiert `de` und `en`, `visible` vier Boolesche Werte, `forecastEnabled` und `online` jeweils einen Booleschen Wert. Das optionale Tagesziel für einen Messwert wird nur als vorhandener Schlüssel in `settings.goals` geführt. Erlaubt sind `water` (ml), `kcal` (kcal) sowie `protein, carbs, fat` (g).

| Einheit im Dokument | Schlüssel in `nutrients` |
| --- | --- |
| kcal | kcal |
| g | protein, carbs, fat, saturatedFat, sugar, fiber, salt |
| mg | sodium, caffeine, vitaminC, vitaminE, vitaminB1, vitaminB2, vitaminB3, vitaminB5, vitaminB6, calcium, iron, magnesium, potassium, zinc, phosphorus |
| µg | vitaminA, vitaminD, vitaminK, vitaminB7, vitaminB9, vitaminB12, selenium, iodine |

Fehlende Nährstoffschlüssel bedeuten „unbekannt“. Für gemessene Nullwerte verwende die Zahl 0. `describe.example_document` enthält Beispiele für alle Sammlungen einschließlich eines Lebensmittels und einer Mahlzeit mit Portion. In der App gelangen Exporte und Sicherungen über Androids Dokumentauswahl an einen selbst gewählten Speicherort. Android importiert die JSON-Datei direkt. Beim CLI-Import steht der Inhalt der Datei im Feld `document`.
