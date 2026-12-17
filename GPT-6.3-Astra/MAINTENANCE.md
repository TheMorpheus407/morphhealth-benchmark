# Lokaler Wartungszugang

`./mh` startet einen eigenen Dart-Prozess unter Linux. Er verwendet [Datenmodell und Validierung](app/lib/core.dart), [Ernährung und Online-Suche](app/lib/nutrition.dart) sowie [Zyklusberechnung](app/lib/cycle.dart) der Android-App. Die Daten in `--data-dir` sind von der App-Installation getrennt. Zur Übernahme zwischen den beiden dient der [portable JSON-Export](FORMAT.md).

```text
./mh --data-dir ABS --key-file ABS [--now RFC3339]
     [--food-base-url HTTPS_ORIGIN] [--food-user-agent STRING]
```

Beide Pfade müssen absolut sein. Der Starter verwendet das installierte Dart und holt bei fehlender Paketkonfiguration die gesperrten Abhängigkeiten über Flutter. Für den ersten Versuch erzeugt diese Befehlsfolge im Projekt ein neues privates Verzeichnis und einen zufälligen 32-Byte-Schlüssel.

```bash
umask 077
mkdir -p .work
demo=$(mktemp -d "$PWD/.work/mh-XXXXXXXX")
python3 -c 'import secrets,sys; open(sys.argv[1],"xb").write(secrets.token_bytes(32))' "$demo/key"
./mh --data-dir "$demo/data" --key-file "$demo/key" --now 2026-09-17T21:15:00+02:00 <<'JSONL'
{"request_id":1,"op":"describe"}
{"request_id":2,"op":"nutrition.day","date":"2024-04-04"}
{"request_id":3,"op":"cycle.forecast","on":"2024-04-04"}
JSONL
```

Für spätere Zugriffe dieselbe Datei behalten. Die Datei enthält ausschließlich **32 rohe Bytes** ohne Kodierung oder abschließenden Zeilenumbruch. Ein regulärer Dateipfad außerhalb des Datenverzeichnisses ist erforderlich. Den Schlüssel getrennt vom Bestand sichern. Bei Verlust kann der Bestand nicht entschlüsselt werden. Ein während der Laufzeit exklusiv gehaltenes [Dateischloss](https://api.dart.dev/dart-io/RandomAccessFile/lock.html) auf `.lock` verhindert gleichzeitige Wartungsprozesse für denselben Bestand. Das Verzeichnis und sein übergeordneter Pfad sollten gegen Änderungen durch andere Benutzer geschützt sein.

Beim ersten erfolgreichen Import entsteht `journal.mhdb`. Der binäre Aufbau ist acht Byte ASCII `MHCLI01\n` mit LF am Ende, zwölf Byte zufälliger Nonce, verschlüsseltes kompaktes UTF-8-Dokument und 16 Byte Authentifizierungstag. [AES-256-GCM](https://pub.dev/documentation/cryptography/latest/cryptography/AesGcm-class.html) authentifiziert zusätzlich die acht Kopfbytes. Jeder Import verwendet eine neue Nonce und ersetzt die Datei nach dem Schreiben und Flush einer verschlüsselten Nachbardatei durch Umbenennen. Eine defekte oder mit anderem Schlüssel erzeugte Datei wird nicht überschrieben. Der Prozess hält das geöffnete Dokument im Arbeitsspeicher. Währenddessen die Dateien nicht von Hand verändern.

Ohne `--now` gilt die lokale Systemzeit. Für einen festen Betrachtungszeitpunkt ein Datum von 1900 bis 2100 mit Uhrzeit einschließlich Sekunden und Offset bzw. Z angeben. Maßgeblich für „heute“ ist der Kalendertag am übergebenen Offset. Eine abweichende Zeitzone des Hosts verschiebt ihn nicht. Die Uhr wird insbesondere für die Prüfung von Perioden beim Import verwendet. Die beiden Auswertungsoperationen verwenden immer das explizit angefragte Datum.

## Protokoll

Eine Anfrage je UTF-8-Zeile auf stdin. Nach jeder Zeile folgt sofort eine UTF-8-Antwortzeile auf stdout, auch bei Eingabefehlern. EOF beendet das Programm. Ein nicht lesbares Eingabeobjekt hat die Antwort-ID null. Die Grenze beträgt 64 MiB pro Eingabezeile, 32 MiB pro kompakt kodiertem Dokument. Nur einmal vorkommende Objektschlüssel verwenden.

```json
{"request_id":"abc","op":"portable.export","ack_plaintext":true}
```

Im Erfolgsfall ist die Antwort ein Objekt mit derselben `request_id`, `ok` gleich true und `data` gemäß der folgenden Tabelle. Im Fehlerfall ersetzt `error` das Feld `data`.

```json
{"request_id":"abc","ok":false,"error":{"code":"invalid_document","field":"entries[0].date"}}
```

| Operation | Weitere Felder | `data` |
| --- | --- | --- |
| `describe` | keine | Beschreibung mit `today`, `schema`, `operations`, `example_document` |
| `portable.export` | `ack_plaintext` genau true | vollständiges Dokument im **Klartext** |
| `portable.import` | `confirm_replace` genau true, `document` als JSON-Objekt | `replaced` gleich true, Anzahlen `entries` und `foods` |
| `nutrition.day` | `date` als YYYY-MM-DD | [Nährstoffsummen, Einzelwerte und Getränke](FOOD.md) |
| `cycle.forecast` | `on` als YYYY-MM-DD | [Historienauswertung](CYCLE.md). Bei deaktivierter Schätzung nur `on` und `status` gleich `disabled` |
| `food.search` | `q` als String mit 1–300 Zeichen, `page` als Ganzzahl von 1 bis 1.000.000 | [Seite mit Lebensmitteln](FOOD.md) |
| `food.lookup` | `barcode` als String mit 4–24 Ziffern | [Lebensmittel](FOOD.md) |

Für einen Testimport das Objekt aus `describe` unter `data.example_document` direkt als Wert von `document` einsetzen. Ein Import ersetzt alle Daten einschließlich Einstellungen. Nach einem Validierungsfehler bleibt der vorherige Datenstand erhalten. Ein Export kann vertrauliche Daten enthalten. stdout und stdin nur in vertrauenswürdigen Umgebungen verwenden und Protokolle nicht ungeprüft speichern.

Nur die beiden expliziten `food.*`-Operationen lösen Online-Abfragen aus. Sie gelten jeweils als Zustimmung für diese einzelne Anfrage, unabhängig von der Android-Einstellung `online`. Origin und User-Agent stammen standardmäßig aus `ENVIRONMENT.json`. Die Optionen erlauben abweichende Werte. Der Origin muss HTTPS ohne Pfad, Zugangsdaten, Query und Fragment verwenden.

### Fehler

- `invalid_json`, `invalid_request`, `line_too_large`, `unknown_operation` und `invalid_date` betreffen die Anfrage.
- `ack_required` und `confirmation_required` verlangen die jeweilige Bestätigung. `invalid_document` nennt in `field` das betroffene Feld oder die verletzte Bedingung.
- `unlock_failed` bedeutet, dass der Bestand beschädigt, ungültig oder mit einem anderen Schlüssel verschlüsselt ist. `storage_failed` bezeichnet einen Dateifehler.
- Bei der Produktsuche sind `invalid_search`, `invalid_barcode`, `not_found`, `invalid_response`, `timeout`, `network`, `rate_limit` und `service` möglich. `request_failed` kennzeichnet sonstige Verarbeitungsfehler.
- Vor Beginn des Protokolls gehen Fehler bei Parametern, Schlüsseldatei oder Dateisperre an stderr mit Exitcode 64, E/A-Fehler mit Exitcode 74.

### Tests

`python3 tests/cli.py` führt lokale Protokoll- und Speichertests in einem temporären Projektunterordner aus. `--large` ergänzt einen Lauf mit 10.000 Mahlzeiten an 2.500 Tagen, `--network` ergänzt die Suche und den Abruf eines Treffers über den bereitgestellten HTTPS-Endpunkt.
