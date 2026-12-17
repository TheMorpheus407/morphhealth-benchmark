# Ernährung und Open Food Facts

App und Wartungsprozess verwenden dieselben Funktionen in [nutrition.dart](app/lib/nutrition.dart). In einem Lebensmittel beziehen sich alle Zahlen in `nutrients` auf **100 g oder 100 ml** der in `unit` genannten Einheit. Es gibt keinen Wechsel der Einheiten je nach Sprache.

| Einheit | Schlüssel |
| --- | --- |
| kcal | `kcal` |
| g | `protein`, `carbs`, `fat`, `saturated_fat`, `sugar`, `fiber`, `salt` |
| mg | `sodium`, `caffeine`, `vitamin_c`, `vitamin_e`, `vitamin_b1`, `vitamin_b2`, `vitamin_b3`, `vitamin_b5`, `vitamin_b6`, `calcium`, `iron`, `magnesium`, `potassium`, `zinc`, `phosphorus` |
| µg | `vitamin_a`, `vitamin_d`, `vitamin_k`, `vitamin_b7`, `vitamin_b9`, `vitamin_b12`, `selenium`, `iodine` |

Je 100 g akzeptiert das Modell pro Nährstoff bis 100 g bzw. 1000 kcal, je 100 ml bis 300 g bzw. 3000 kcal. Diese Grenzen dienen der Plausibilitätsprüfung und sind keine Tagesziele. Fehlende Werte werden weggelassen, bekannte Nullen stehen als Zahl 0 im Dokument. Das optionale Feld `estimated` nennt die Schlüssel geschätzter Werte.

## Mengen und Tageswerte

Jeder Verzehr bewahrt den dann verwendeten Lebensmittelstand in `food`. Ein Beispiel mit 370 kcal pro 100 g und 50 g pro Portion ergibt bei 1,5 Portionen 370 × 1,5 × 50 / 100 = 277,5 kcal. Für Portionen muss `serving` in der Basiseinheit des Lebensmittels angegeben sein. Beim Wechsel zwischen g und ml ist `density` in g/ml erforderlich. Umrechnung von ml in g durch Multiplikation mit der Dichte, umgekehrt durch Division. Die Berechnung verwendet die Zahlen vor der Anzeigerundung.

`nutrition.day` wählt Einträge nach ihrem gespeicherten Kalenderdatum `date` aus. Das Ergebnis enthält folgende Felder.

| Feld | Inhalt |
| --- | --- |
| `date` | abgefragtes Datum als YYYY-MM-DD |
| `meals` | Liste je Verzehreintrag mit `id`, `meal`, `nutrients` für die tatsächlich verzehrte Menge und `estimated` |
| `totals` | Summe der bekannten Werte je Schlüssel, einschließlich zusätzlich eingetragenem Koffein |
| `missing` | Anzahl der Verzehreinträge ohne Angabe je Schlüssel, Einträge mit Anzahl 0 entfallen |
| `estimated` | Liste aller Schlüssel mit mindestens einem geschätzten Beitrag |
| `water_ml` | Summe der Wassereinträge in ml |
| `extra_caffeine_mg` | separat protokolliertes Koffein in mg |
| `caffeine_mg` | gesamte bekannte Koffeinmenge in mg, einschließlich der Lebensmittel |

Bei unbekannten Werten eines Lebensmittels kann in `totals` eine Teilsumme stehen. Fehlen alle Beiträge für einen Schlüssel, entfällt er. Die drei separaten Zahlen für Wasser und Koffein liefern auch bei leerer Summe 0. Für die Vollständigkeit des Koffeinwerts ist `missing.caffeine` maßgeblich. Eine zusätzliche Wasser- oder Koffeinbuchung verändert die Zahl der unvollständigen Lebensmittel nicht.

## Online-Abfragen

Quelle für Produkte ist [Open Food Facts](https://openfoodfacts.github.io/openfoodfacts-server/api/) (ODbL, Datenbankinhalte unter DbCL). Die Daten stammen aus Gemeinschaftsbeiträgen und können fehlerhaft oder unvollständig sein. Der Client ruft weder Bilder noch andere externe Produktverweise ab.

Die Texteingabe löst erst bei ausdrücklicher Suche einen HTTPS-GET an `/cgi/search.pl` mit `search_terms`, `search_simple=1`, `action=process`, `json=1`, `page`, `page_size=20` und einer Feldprojektion aus. Die Barcodeabfrage verwendet `/api/v3.6/product/{barcode}.json` mit Feldprojektion. Das System prüft TLS-Zertifikate. Weiterleitungen sind gesperrt. Je Anfrage gelten 7 Sekunden für den Verbindungsaufbau, insgesamt 15 Sekunden und 6 MiB Antwortdaten. Es gibt keine automatischen Wiederholungen.

- `food.search` liefert `foods` als Liste von bis zu 20 Lebensmitteln, die abgefragte Ganzzahl `page`, die Trefferzahl `count` als Ganzzahl oder null und `has_more` als Wahrheitswert. Produkte ohne gültige Barcode-ID werden übersprungen. Eine leere Trefferliste ist gültig.
- `food.lookup` liefert ein einzelnes Lebensmittel. Die Produktnummer bleibt ein String. Die Datenbank kann führende Nullen normalisieren. Die stabile ID in beiden Antworten ist `off-` gefolgt von der zurückgelieferten Produktnummer. Produktnamen werden in der Reihenfolge deutsche Bezeichnung, Hauptbezeichnung und englische Bezeichnung ausgewählt. Falls diese fehlen, folgen die Gattungsbezeichnung und als letzte Möglichkeit der Barcode.
- Die Antworten verwenden dasselbe Lebensmittelobjekt wie der [Datenexport](FORMAT.md). Das Ergebnis kann als `food` eines Verzehreintrags übernommen werden. `favorite` beginnt mit false.

Die [strukturierte Nährwerttabelle](https://openfoodfacts.github.io/openfoodfacts-server/dev/ref-perl-pod/ProductOpener/Nutrition.html) wird vorrangig aus `nutrition.aggregated_set` für das verkaufte Produkt gelesen. Als Ersatz kommt ein geeigneter `input_sets`-Eintrag infrage. Angaben pro Portion werden bei bekannter Portionsgröße umgerechnet. Das Feld `value` zählt, `value_computed` wird ausgelassen. Als geschätzt markierte Quellen und Näherungszeichen bleiben als `estimated` sichtbar. Die ältere Suche liefert häufig weniger Mikronährstoffe als der Produktabruf.

Bei [älteren Nährwertfeldern](https://openfoodfacts.github.io/documentation/docs/Product-Opener/schemas/schemas/product_nutrition/) nutzt der Client die normalisierten `nutriments.*_100g`-Werte, ersatzweise `*_serving` mit Portionsgröße. Der zugehörige `*_unit`-Wert beschreibt die ursprüngliche Eingabe und wird nur für einen Rückgriff auf `*_value` bei bekanntem Bezug eingesetzt. Die Energie wird bevorzugt aus kcal übernommen, kJ werden durch 4,184 geteilt. Für Vitamin B3, B5, B7 und B9 werden unter anderem `vitamin-pp`, `pantothenic-acid`, `biotin` und `folates` berücksichtigt.

Die App übernimmt keine bloßen Ober- und Untergrenzen, ungültigen Zahlen oder Mengen außerhalb der Plausibilitätsgrenzen. Ein Natriumwert, der die angegebene Salzmasse um mehr als 10 mg überschreitet, entfällt bei ungeschätzter Salzangabe wegen möglicher Einheitenfehler. Eine zum Nährwertbezug widersprüchliche Portionsangabe, etwa ml bei ausdrücklich auf g bezogenen Daten, entfällt ebenfalls. Es gibt keine pauschale Annahme einer Dichte. Auf der Verpackung nachsehen und nötigenfalls eigene Lebensmittel anlegen.
