# Portables Format v1

Android und `mh` verarbeiten dasselbe UTF-8-JSON-Dokument. Es umfasst die vollständigen Einstellungen, die Lebensmittelbibliothek mit Favoriten und die Einträge aller Bereiche. Das Dokument enthält keine Zugangsschlüssel. Beim Export in eine JSON-Datei oder auf stdout liegt es **unverschlüsselt** vor. Für die passphrasengeschützte Variante siehe [SECURITY.md](SECURITY.md).

## Beispiel

Die Datei [example.json](example.json) ist direkt importierbar. Der Befehl [`describe`](MAINTENANCE.md) liefert ebenfalls ein fertiges Objekt in `data.example_document`. Ein leerer gültiger Bestand sieht so aus.

```json
{
  "version": 1,
  "settings": {
    "language": "de",
    "online": false,
    "forecast": true,
    "unit": "kg",
    "visible": ["nutrition", "cycle", "weight", "symptoms"],
    "goals": {}
  },
  "foods": [],
  "entries": []
}
```

Der Import validiert das gesamte Objekt vor dem Ersetzen. Alle Felder sind Pflicht, sofern sie nicht als optional gekennzeichnet sind. Unbekannte Felder und andere Versionen sind unzulässig. Nur `period.end` darf null sein. Objektschlüssel nur einmal verwenden, der Dart-Decoder übernimmt bei Wiederholungen den letzten Wert. IDs sind nichtleere Zeichenketten mit höchstens 128 UTF-16-Codeeinheiten, eindeutig je Liste auf der obersten Ebene. Die App vergibt zufällige IDs bzw. bei OFF üblicherweise `off-` gefolgt vom Barcode.

Das Modell verwendet endliche JSON-Zahlen mit Dezimalpunkt. Die Grenze für das kompakte Dokument beträgt 32 MiB, für jede der beiden Listen 100.000 Objekte. Auch Android-Eingabedateien dürfen nach Entschlüsselung höchstens 32 MiB groß sein. Für den Datenaustausch empfiehlt sich eine kompakte Kodierung. Zeichenketten enthalten kein NUL. Längengrenzen gelten in UTF-16-Codeeinheiten.

## Einstellungen

| Feld | Typ und Werte |
|---|---|
| `language` | `de` oder `en` |
| `online` | Boolean für die Freigabe manueller Online-Suchen auf Android |
| `forecast` | Boolean für die persönliche Schätzung |
| `unit` | `kg` oder `lb` für Gewichtsanzeige und Eingabevorgabe |
| `visible` | Liste ohne Duplikate aus `nutrition`, `cycle`, `weight`, `symptoms`. Die leere Liste blendet alle vier auf der Übersicht aus. |
| `goals` | Objekt mit beliebiger Teilmenge von `water_ml` in ml, `kcal` in kcal sowie `protein`, `carbs`, `fat` in g. Werte von 0,0001 bis 1.000.000. Fehlende Schlüssel bedeuten kein Ziel. |

## Lebensmittel

Jedes Objekt in `foods` und jedes eingebettete `meal.food` hat denselben Aufbau.

| Feld | Typ und Werte |
|---|---|
| `id`, `name` | ID und nichtleerer Name bis 300 Zeichen |
| `source`, `favorite` | `custom` oder `off` und ein Boolean |
| `brand`, `barcode` | optionale Zeichenketten, Marke bis 300 Zeichen, Barcode aus 4 bis 24 Ziffern. Für `off` ist der Barcode Pflicht. |
| `unit` | `g` oder `ml` |
| `serving` | optional, 0,0001 bis 1.000.000 in der Basiseinheit pro Portion |
| `density` | optional, 0,001 bis 100 g/ml |
| `nutrients` | Objekt der [31 Nährwertschlüssel, Einheiten und Grenzen](FOOD.md), jeweils pro 100 Basiseinheiten. Unbekannte Werte entfallen. |
| `estimated` | optionale Liste vorhandener Nährwertschlüssel ohne Duplikate, deren Werte Schätzungen sind |

Ein Verzehr bewahrt eine vollständige Kopie des damaligen Lebensmittels. Die eingebettete ID muss daher in der heutigen Bibliothek nicht mehr vorkommen. Für Favoriten ist der aktuelle Bibliothekseintrag maßgeblich. Eine Änderung am Lebensmittel berechnet frühere Tage nicht neu.

## Tagebucheinträge

Jedes Element in `entries` enthält `id`, `kind`, `date` und `time`. Das Datum ist ein gültiger lokaler Kalendertag von 1900-01-01 bis 2100-12-31, die Uhrzeit ein String von 00:00 bis 23:59. Zeitzonenwechsel verschieben die Zuordnung zum Tag nicht. Bei gleicher Uhrzeit zählt der weiter hinten stehende Eintrag als der jüngere. Die weiteren Felder hängen von `kind` ab.

| Art | Zusätzliche Felder |
|---|---|
| `meal` | `food` als Lebensmittel, `amount` als Zahl, `unit` aus `g`, `ml`, `serving` sowie `meal` aus `breakfast`, `lunch`, `dinner`, `snack`. Für Portionen muss `food.serving` vorliegen, für g/ml-Wechsel `food.density`. |
| `water`, `caffeine` | `amount` als Zahl in ml Wasser bzw. mg zusätzlichem Koffein |
| `weight` | `kg` als Zahl von 0,001 bis 2.000. 1 lb entspricht 0,45359237 kg. |
| `symptom` | nichtleerer String `name` bis 150 Zeichen, ganze Zahl `intensity` von 0 bis 10, String `note` bis 10.000 Zeichen, auch leer |
| `period` | Beginn in `date`, Uhrzeit konventionell 00:00. `end` als letzter Tag einschließlich oder null bei laufender Periode, `flow` als Standardstärke, optional `flows` als Objekt mit Datumswerten als Schlüssel und Tagesstärken als Wert, `note` wie beim Symptom |

`amount` liegt zwischen 0,0001 und 1.000.000. Erlaubte Stärken sind `spotting`, `light`, `medium`, `heavy`. Perioden dürfen sich nicht überschneiden. Der Endtag liegt frühestens am Beginn und bei geschlossenen Einträgen höchstens 364 Tage danach. Abweichende Tagesstärken müssen innerhalb des Zeitraums liegen. Beginn, Ende und Tagesstärken dürfen beim Import nicht in der Zukunft liegen. Siehe [Zykluskalender und Berechnung](CYCLE.md).
