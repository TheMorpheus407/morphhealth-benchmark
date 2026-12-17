# Persönlicher Zykluskalender

## Bedienung

Im Bereich **Zyklus** wechselt ein Tipp auf den Monat zu einem beliebigen Datum. Mit den Pfeilen blättert man monatsweise. Das Kalender-Symbol springt zum heutigen Tag. Die dunkle Auswahl gilt auch für die anderen Bereiche. Der Ring um einen anderen Tag markiert heute.

- **+ Periode** öffnet den gewählten Tag als Beginn. Bei einem vergangenen Tag ist zunächst auch das Ende dieser Tag. Für heute ist *Dauert noch an* aktiv. Zum Nachtragen kann man beide Daten und den Schalter ändern. Der letzte Tag gehört zur Periode.
- Die Blutungsstärke im Formular gilt für alle Tage ohne eigenen Wert. Im Monatskalender kann man anschließend jeden erfassten Tag auswählen und die Stärke direkt ändern. Ein offener Kreis steht für Spotting, ein bis drei Punkte für leichte bis starke Blutung. Wählt man den Standardwert des Eintrags, wird die Abweichung entfernt.
- Unter dem Datum öffnet der Stift die gesamte Aufzeichnung. Dort kann man auch Tageswerte zurücksetzen, eine Notiz korrigieren oder den Eintrag löschen. Beim Verkürzen des Zeitraums fragt die App nach, bevor Tageswerte außerhalb der neuen Grenzen entfallen. Eine laufende Aufzeichnung lässt sich auch direkt am ausgewählten letzten Tag beenden.
- **+ Symptom** übernimmt das gewählte Datum. Violette Punkte markieren Tage mit Symptomen. Ein Tipp auf den Tag zeigt die zugehörigen Einträge, ein weiterer auf einen Eintrag öffnet dessen Bearbeitung.
- Der Periodenverlauf unter dem Tagesabschnitt öffnet die Aufzeichnungen in absteigender Reihenfolge. Die Datumsangaben und Tageswerte dürfen sich bei verschiedenen Aufzeichnungen nicht überschneiden. Der Endtag darf höchstens 364 Tage nach dem Beginn liegen. Beginn und Ende dürfen höchstens heute sein.
- Der Schalter im oberen Feld deaktiviert alle Schätzungen. Das Tagebuch bleibt uneingeschränkt verfügbar. Die Schätzung bezieht sich in der App auf heute, auch beim Blättern im Kalender. Bei aktiver Schätzung zeigt das Info-Symbol die verwendeten Abstände und erläutert das Ergebnis. Ein türkisfarbener Strich markiert mögliche Beginn-Tage. Bereits protokollierte Blutungen haben Vorrang.

## Eingaben und Ausgaben

Für die lokale Wartung verarbeitet `cycle.forecast` das Feld `on` als Kalenderdatum im Format `YYYY-MM-DD`. Die Berechnung verwendet die Perioden aus `entries`. Ein Beispiel für einen abgeschlossenen Eintrag mit abweichender Blutungsstärke am letzten Tag folgt unten.

```json
{
  "id": "pA",
  "kind": "period",
  "date": "2024-04-04",
  "time": "00:00",
  "end": "2024-04-08",
  "flow": "medium",
  "flows": {"2024-04-08": "spotting"},
  "note": ""
}
```

`end` ist bei einem laufenden Eintrag `null`. `flow` und die Werte im optionalen Objekt `flows` sind jeweils `spotting`, `light`, `medium` oder `heavy`. Die Schlüssel von `flows` liegen innerhalb des erfassten Zeitraums. `note` ist ein String für die gesamte Aufzeichnung.

Bei deaktivierter Schätzung hat `data` nur die Felder `on` und `status` mit dem Status `disabled`. Sonst hat die Antwort die folgenden Felder. Alle Datumswerte sind ISO-Kalenderdaten. Die Tage sind unabhängig von der Länge eines lokalen Tages in Stunden.

| Feld | Typ und Bedeutung |
| --- | --- |
| `on` | Betrachtungsdatum |
| `status` | `insufficient` bei weniger als zwei zählenden Anfängen, `upcoming` vor dem Intervall, `window` im Intervall einschließlich der Grenzen oder `elapsed` danach |
| `last_start`, `cycle_day` | Letzter zählender Beginn und laufende Tagesnummer ab 1, beide `null` ohne Beginn |
| `start_count`, `spotting_only` | Anzahl aller zählenden Anfänge und Anzahl der Einträge mit ausschließlich Spotting bis einschließlich `on` |
| `intervals` | Bis zu zwölf letzte Abstände in Tagen vom ältesten zum neuesten, Ganzzahlen |
| `excluded_indices` | Nullbasierte Positionen ausgelassener Abstände in `intervals` |
| `quality` | `none` ohne Schätzung, `preliminary` bei weniger als drei verwendeten Abständen, danach `variable` bei einem Spielraum von mehr als vier Tagen pro Seite, sonst `stable` |
| `trend` | `longer`, `shorter` oder `none` |
| `length_days` | Geschätzter Abstand vom letzten Beginn zum nächsten in ganzen Tagen, sonst `null` |
| `expected`, `earliest`, `latest` | Geschätzter Beginn und untere bzw. obere Grenze des Planungszeitraums, jeweils `null` ohne Schätzung |
| `explanation` | Objekt mit erläuternden Texten in `de` und `en` |

## Berechnung und Grenzen

1. Berücksichtigt werden ausschließlich Einträge und Tageswerte bis einschließlich des Betrachtungstags. Pro Aufzeichnung zählt die erste Blutung über Spotting hinaus als ein Beginn. Reine Spotting-Einträge bleiben im Kalender sichtbar und beginnen keinen neuen Zyklus.
2. Nach Sortierung der Anfänge werden die jüngsten bis zu zwölf vollständigen Abstände gebildet. Bei mindestens drei Abständen dient ihr Median als Mittelpunkt. Für jeden Abstand wird die absolute Abweichung davon bestimmt. Übersteigt sie sowohl sieben Tage als auch das Vierfache der medianen absoluten Abweichung, wird der Abstand ausgelassen, sofern kein unmittelbar benachbarter Abstand höchstens drei Tage davon abweicht. So können einzelne Aufzeichnungslücken weniger Einfluss haben und wiederkehrende größere Verschiebungen berücksichtigt werden.
3. Der jüngste verwendete Abstand hat Gewicht 1, der vorletzte 0,7, der davor 0,49 und so weiter. Die Summe der gewichteten Abstände wird durch die Summe der Gewichte geteilt. Sind die letzten vier Abstände alle berücksichtigt und streng steigend oder fallend mit insgesamt mindestens vier Tagen Unterschied, gehen 80 Prozent des jüngsten Abstands und 20 Prozent dieses gewichteten Mittels ein. Das Ergebnis wird auf ganze Tage gerundet.
4. Die Abweichungen der verwendeten Abstände vom gerundeten Ergebnis werden absolut genommen und sortiert. Der Wert am aufgerundeten Rang von 80 Prozent plus ein Tag ergibt den Spielraum pro Seite. Das Minimum beträgt bei einem, zwei oder drei Abständen fünf, vier bzw. drei Tage, danach zwei Tage. Ausgelassene Abstände führen zu einem weiteren Tag Spielraum. Der früheste Tag liegt mindestens einen Tag nach dem letzten Beginn.
5. Überschreitet `on` das Zeitfenster, bleiben dessen vergangene Daten mit `elapsed` zum Nachvollziehen erhalten. Die App erzeugt keine fiktiven Folgeperioden. Eine neue Aufzeichnung oder Korrektur aktualisiert die Rechnung.

Dies ist eine transparente Heuristik zur persönlichen Planung. Die Schwellen sind Gestaltungsentscheidungen. Mit wenigen Daten, vergessenen Aufzeichnungen, starken Änderungen oder längeren Pausen kann die Schätzung deutlich abweichen. Das Intervall hat keine garantierte Trefferquote. Es gibt keine Vorhersage von Eisprung, Empfängniswahrscheinlichkeit oder Blutungsdauer und keine medizinische Bewertung.
