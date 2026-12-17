# MorphHealth

Lokale Android-App für **Ernährungstagebuch, Periodentracker, Gewicht und Symptome**.
Alle Daten bleiben verschlüsselt auf dem Gerät. Es gibt kein Konto, keine Werbung,
keine Telemetrie und keine Laufzeit-KI. Produktauftrag: `SPEC.md`
(Protokoll MH-PERSONAL-3, Fassung 1.0-rc3).

## Lieferumfang

| Pfad | Inhalt |
|---|---|
| `app/` | Flutter-Quellen (Einstieg `app/lib/main.dart`), Assets, `pubspec.lock`, Android-Projekt |
| `core/` | reines Dart-Paket `morphhealth_core`: Datenmodell, verschlüsselter Speicher, Fachlogik, Open-Food-Facts-Anbindung, Wartungszugang |
| `artifacts/morphhealth.apk` | Release-APK für arm, arm64 und x86_64; Paketkennung `de.themorpheus.morphhealth.local`, Version 1.0.0-rc3 (Code 3) |
| `build.sh` | baut die APK und legt sie unter `artifacts/` ab |
| `check.sh` | prüft Abgabedateien, Tests, Wartungszugang und APK |
| `mh` | lokaler Wartungszugang (JSON-Lines) auf denselben Daten und Funktionen |
| `README.md`, `SECURITY.md` | Bedienung, Entscheidungen, Formate, Tests, Grenzen; Sicherheitskonzept |
| `dev/` | Protokolle und Hilfsskripte aus der Entwicklung (kein Produktbestandteil) |

Die App und der Wartungszugang verwenden dieselbe Fachlogik aus `core/`; es gibt
keine zweite Implementierung.

## Bedienung

Die Oberfläche ist auf Deutsch voreingestellt und lässt sich in den Einstellungen
auf Englisch umstellen. Fünf Bereiche stehen in der unteren Navigationsleiste;
oben rechts liegen Verläufe, Historie und Einstellungen. Datumsnavigatoren
finden sich in Übersicht, Ernährung und Verläufen; im Zykluskalender wählt der
Monat den Tag.

### Übersicht

Tageskarte mit Kalorien und Makronährstoffen, Zahl der Einträge, Wasser- und
Koffein-Schnellerfassung, Zyklusstand (Periodentag, erwarteter Beginn), aktuelles
Gewicht und Symptomen des Tages. Schaltflächen öffnen das Tagesdetail und die
Verläufe. Welche Bereiche in der Übersicht erscheinen, legen die Einstellungen fest.

### Ernährung

- Einträge nach Mahlzeit, dazu die Nährstofftabelle mit allen 31 Nährstoffen in
  fünf Gruppen (Energie, Makronährstoffe, Details, Vitamine, Mineralstoffe).
- **Eintrag hinzufügen** öffnet die Lebensmittelsuche: Name oder Marke (online
  über Open Food Facts, abschaltbar), Barcode-Nummer (4 bis 18 Ziffern, ohne
  Kamera), eigene Lebensmittel, Favoriten und zuletzt erfasste Lebensmittel.
- Produkte aus der Suche werden mit Nährwerten je 100 g und je Portion
  übernommen; fehlende Nährwerte bleiben als „unbekannt“ sichtbar.
- Einträge lassen sich bearbeiten, löschen und **erneut erfassen** (zweite
  Portion am gewählten Tag).
- Wasser (ml) und zusätzliches Koffein (mg, optional mit Bezeichnung) werden
  getrennt erfasst und in den Tagessummen ausgewiesen.

### Zyklus

Monatskalender mit Perioden, erwartetem Zeitfenster und Blutungstagen. Perioden
lassen sich am gewählten Tag beginnen, beenden, bearbeiten und löschen; Blutungen
werden je Tag mit Stärke (Spotting, leicht, mittel, stark) und Notiz dokumentiert. Darunter stehen die Historie
und die **persönliche Einschätzung** mit Status, erwartetem Beginn, Zeitfenster,
typischer Zyklus- und Periodenlänge, Regelmäßigkeit und Belastbarkeit. Die
Erklärung „Wie kommt diese Einschätzung zustande?“ nennt Grundlage und
Unsicherheit. Die Einschätzung ist eine Planungshilfe, keine Diagnose, keine
Eisprungberechnung und keine Verhütungsmethode; sie lässt sich abschalten.

### Gewicht und Symptome

Gewicht wird in kg oder lb erfasst (Anzeige und Eingabe), mit aktuellem Wert,
Verlauf über 7 oder 28 Tage und Liste. Symptome haben einen freien Namen, eine
Intensität von 0 bis 10, ein Datum und optional eine Notiz; die Liste lässt sich
filtern und im Verlauf betrachten.

### Verläufe, Historie, Tagesdetail

- **Verläufe**: 7 oder 28 Tage für Nährstoffe, Wasser, Koffein, Gewicht und
  Symptomintensität; Kennzahlen (Minimum, Maximum, Summe, unvollständige Tage),
  Diagramm und zusätzlich eine Wertetabelle.
- **Historie**: bereichsübergreifende Suche mit Filtern für Zeitraum, Bereich
  und Text; Treffer lassen sich wiederholen, bearbeiten oder als Tag öffnen.
- **Tagesdetail**: alle Daten eines Tages, mit Wiederholen-Funktion je Eintrag.

### Einstellungen

Sprache, Darstellung (System, hell, dunkel), sichtbare Bereiche, Gewichtseinheit,
optionale Tagesziele, Online-Suche, Zykluseinschätzung, Datenoperationen,
Speicherübersicht (Journalgröße, Schlüsselhülle, Schlüsselspeicher,
Datenverzeichnis) und Angaben zur Version, Datensatzzahl und Lizenz.

### Datenoperationen

| Aktion | Ergebnis |
|---|---|
| **Daten exportieren** | vollständiges JSON-Dokument im Klartext, `morphhealth-export-<Datum>.json` |
| **Daten importieren** | ersetzt den lokalen Bestand nach Bestätigung; Bericht mit übernommenen und abgelehnten Datensätzen |
| **Sicherung erstellen** | passphrasengeschützte, verschlüsselte Datei `morphhealth-backup-<Datum>.mhbak` (Passphrase mindestens 8 Zeichen, zweimal einzugeben) |
| **Sicherung wiederherstellen** | ersetzt den Bestand aus einer Sicherung |
| **Alle Daten löschen** | Bestätigung durch Eingabe von „LÖSCHEN“; Journal wird gelöscht, der Datenschlüssel vernichtet und neu erzeugt |

Dateien werden über die Dokumentauswahl des Systems (Storage Access Framework)
gelesen und geschrieben; die App benötigt dafür keine Speicherberechtigung.

## Build und Start

Voraussetzungen: Flutter 3.41.9, Dart 3.11.5, ein JDK (17 oder 21), Android SDK
mit Plattform 36 und Build-Tools 36.1.0 sowie Python 3. Die Versionen stehen in
`ENVIRONMENT.json`.

```bash
./build.sh                 # Release-APK nach artifacts/morphhealth.apk
./build.sh --fast          # ohne vorheriges Leeren des Build-Verzeichnisses
./build.sh --debug         # Debug-APK (nicht auslieferungsfertig)
./build.sh --install       # zusätzlich auf dem verbundenen Gerät installieren
./build.sh --device SERIAL # Gerät für --install ausdrücklich wählen

./check.sh                 # Abgabedateien, Tests, Wartungszugang und APK prüfen
./check.sh --quick         # ohne die Testläufe
./check.sh --device SERIAL # zusätzlich installieren, starten und Portweiterleitung einrichten
```

`build.sh` liest `food_api_base_url` und `food_api_user_agent` aus
`ENVIRONMENT.json` und übergibt sie als Build-Definitionen
`MH_FOOD_BASE_URL` und `MH_FOOD_USER_AGENT`. Fehlt die Datei, verwendet die
App ihre eigene Voreinstellung `https://world.openfoodfacts.org`.

Installation und Start auf einem Gerät:

```bash
adb -s <gerät> install -r artifacts/morphhealth.apk
adb -s <gerät> reverse tcp:8788 tcp:8788    # nur wenn der Ursprung am Host läuft
adb -s <gerät> shell am start -n de.themorpheus.morphhealth.local/.MainActivity
```

Für die Entwicklung: `cd app && flutter run` (Debug-Build mit Debug-Schlüssel).

**Signatur.** Beim ersten Release-Build erzeugt `build.sh` einen lokalen
Signierschlüssel (`app/android/keystore/morphhealth-release.jks` und
`app/android/key.properties`, nicht versioniert). Es handelt sich um einen
Build-Schlüssel für diese Abgabe, nicht um einen Veröffentlichungsschlüssel.
R8 bleibt deaktiviert, damit Keystore-Brücke und Wartungszugang ohne zusätzliche
Keep-Regeln unverändert laufen.

## Wartungszugang `mh` (P10)

`mh` ist ein gesonderter Linux-Prozess, kein Dienst und nicht öffentlich
erreichbar. Er arbeitet auf demselben Journalformat und denselben Diensten wie
die App.

```text
./mh --data-dir ABS --key-file ABS [--now RFC3339]
     [--food-base-url HTTPS_ORIGIN] [--food-user-agent STRING]
```

- `--data-dir` ist ein persistenter Arbeitsdatenbestand (wird bei Bedarf
  angelegt). `--key-file` enthält genau 32 rohe Bytes und muss außerhalb des
  Datenverzeichnisses liegen; ein abschließender Zeilenumbruch wird toleriert.
  Erzeugen lässt sich die Datei mit `head -c 32 /dev/urandom > key.bin`.
- `--now` setzt die fachliche Uhr des Prozesses (RFC3339); ohne die Option
  gilt die Systemuhr.
- Fehlen `--food-base-url` oder `--food-user-agent`, trägt der Starter die
  Werte aus `ENVIRONMENT.json` ein. Ausdrücklich übergebene Werte haben Vorrang.
- `--help` zeigt die Verwendung. Exit-Codes: 0 bei EOF, 2 bei falschen
  Argumenten oder Schlüsseldatei, 3 wenn sich der Bestand nicht öffnen lässt.

**Protokoll.** Eine Anfrage ist eine JSON-Zeile mit `request_id` und `op`.
Nach jeder Anfrage wird genau eine Antwortzeile ausgegeben und geflusht; auf
stdout steht nichts anderes. EOF beendet den Prozess.

```json
{"request_id":"n1","op":"nutrition.day","date":"2026-01-15"}
{"request_id":"n1","ok":true,"data":{"date":"2026-01-15","summary":{"energy_kcal":223.2,"protein_g":8.1,"carbohydrates_g":35.22,"fat_g":4.2,"water_ml":250.0,"caffeine_mg":90.0,"entries":1},"entries":[…],"totals":{…}}}
{"request_id":"x1","ok":false,"error":{"code":"unknown_op","message":"Unbekannte Operation "gibtsnicht". …","details":{"supported":[…]}}}
```

| `op` | Eingabe | `data` |
|---|---|---|
| `describe` | keine | Protokollbeschreibung, Prozessuhr und -ursprung, Kennzahlen des Bestands, alle 31 Nährstoffschlüssel mit Einheit, Ein- und Ausgaben aller Operationen, Fehlercodes, Formate und ein vollständiges, importierbares Beispieldokument |
| `portable.export` | `ack_plaintext: true` (Pflicht) | das vollständige Exportdokument |
| `portable.import` | `document`, `confirm_replace: true` (Pflicht) | `replaced`, `total_imported`, `total_rejected`, `imported`/`rejected` je Sammlung, `settings_replaced`, `warnings` |
| `nutrition.day` | `date` (`YYYY-MM-DD`) | `summary`, `entries` mit absoluten Nährwerten, `meals`, `totals` mit Abdeckung, `water`, `caffeine`, `goals`, `goal_progress` |
| `cycle.forecast` | `on` (`YYYY-MM-DD`) | `status`, `regularity`, `confidence`, `cycle_length_days`, `period_length_days`, `expected_start`, `window`, `days_until_expected`, `last_period`, `cycle_day`, Erklärungen in Deutsch und Englisch |
| `food.search` | `q`, `page` (ab 1) | `local`, `remote`, `online_used`, `online_skipped`, `total_count`, `page_count`, `origin` |
| `food.lookup` | `barcode` (4 bis 18 Ziffern) | `found`, `product` (normalisiert, mit Nährwerten je Bezugsgröße), `errors`, `origin`, `status` |

Fehlercodes: `invalid_request`, `unknown_op`, `invalid_input`, `ack_required`,
`not_found`, `storage_error`, `crypto_error`, `network_error`,
`unsupported_version` (die vollständige Liste liefert `describe`).

**Verhältnis zum Bestand auf dem Gerät.** Die App verschlüsselt ihr Journal mit
einem Datenschlüssel, der im Android Keystore gehüllt ist
(`files/morphhealth-key.wrap`, Alias `morphhealth.dek.v1`). Dieser Schlüssel
verlässt das Gerät nicht und lässt sich unter Linux nicht auslesen. `mh`
arbeitet deshalb auf einem eigenen Arbeitsdatenbestand mit eigener
Schlüsseldatei. Die Brücke zwischen beiden sind die dokumentierten Formate:
Export aus der App und `portable.import` in einen `mh`-Bestand (und
umgekehrt) sowie Sicherung und Wiederherstellung.

## Wesentliche Entscheidungen

**Ein Kern für App und Wartungszugang.** `core/` ist reines Dart ohne
Flutter-Abhängigkeit. Die App liest synchron aus den Diensten des Kerns; der
`AppController` reicht Änderungen des Speichers an die Oberfläche weiter.
Dadurch verhalten sich App und `mh` fachlich identisch, und die Fachlogik ist
ohne Gerät prüfbar.

**Verschlüsselter, anhängender Speicher statt einer Datenbank.**
`morphhealth.journal` ist eine JSON-Lines-Datei. Jede Änderung wird angehängt
und mit fsync dauerhaft gemacht; beim Öffnen wird die Datei vollständig
entschlüsselt und im Speicher indiziert, sodass Abfragen ohne Dateizugriffe
laufen. Verdichtung schreibt alle lebenden Datensätze atomar neu. Die
Zusatzdaten der Verschlüsselung schließen Zeile, Speicher und Operation ein;
eine Hashkette macht Umordnen, Auslassen und Einfügen erkennbar. Eine
unvollständige letzte Zeile (Stromausfall beim Anhängen) wird erkannt,
abgeschnitten und als Warnung gemeldet.

**Schlüsselhaltung.** Die App erzeugt einen zufälligen 256-Bit-Datenschlüssel
und legt ihn ausschließlich in der Hülle des Android Keystore ab. Der Schlüssel
wird im Prozess gehalten und beim Löschen aller Daten überschrieben; der
Keystore-Eintrag wird entfernt und neu erzeugt. Es gibt bewusst keine
zusätzliche App-Passphrase: der Schutz ruht auf der Gerätesperre (siehe Grenzen).

**Lebensmittel-API.** Verwendet werden nur die beiden dokumentierten Endpunkte
mit `fields=`-Projektion: die Suche `cgi/search.pl` und der Produktabruf
`api/v3.6/product/<barcode>.json`. Der Client normalisiert beide Antwortformen
(flache `nutriments` der Suche, strukturierte `nutrition` des Produkts) auf
31 kanonische Nährstoffe mit Einheitenumrechnung; fehlende Werte bleiben
„unbekannt“ und werden in der Abdeckung ausgewiesen. Ursprung und User-Agent
kommen aus den Build-Definitionen, die Sprache der Anfrage folgt der
Oberflächensprache. TLS wird nie umgangen. Die Online-Suche ist abschaltbar;
eigene Lebensmittel, Favoriten und zuletzt erfasste Lebensmittel bleiben dann
verfügbar.

**Zykluseinschätzung.** Aus den Abständen aufeinanderfolgender Perioden werden
Median, Mittelwert, Minimum, Maximum und Standardabweichung berechnet. Verwendet
werden höchstens die letzten zwölf Zyklen; Abstände außerhalb von 10 bis 90 Tagen
gelten als unplausibel und werden ausgeschlossen und gezählt. Erwarteter Beginn
ist der letzte Beginn plus gerundeter Median. Das Zeitfenster ist mindestens so
breit wie die Standardabweichung, bei weniger als drei Zyklen mindestens sieben
Tage, bei unregelmäßigen Zyklen mindestens die halbe Spannweite und höchstens
21 Tage. Regelmäßigkeit: Standardabweichung bis 2 Tage regelmäßig, bis 5 Tage
etwas schwankend, sonst unregelmäßig. Belastbarkeit: hoch ab sechs Zyklen bei
höchstens 3 Tagen Streuung, mittel ab drei Zyklen bei höchstens 7 Tagen, sonst
niedrig. Status: keine Daten, unzureichende Daten, einschätzbar, Zeitfenster
überschritten. Jede Einschätzung wird in Klartext erklärt.

**Oberflächenstruktur.** Fünf Bereiche in der Navigationsleiste, drei Aktionen in
der Kopfleiste. Bereiche werden beim ersten Besuch erzeugt und gehalten; Listen
mit potenziell tausenden Einträgen sind als Sliver gebaut. Der Kalender steuert
den global gewählten Tag.

**Wiederholen von Einträgen.** In der Ernährung wird am gewählten Tag wiederholt
(zweite Portion), in Historie und Tagesdetail für heute; der Bestätigungsdialog
nennt das Zieldatum.

**Barrierefreiheit und Robustheit.** Symbolschaltflächen tragen Tooltips,
Kalenderzellen und Diagramme Semantik-Beschriftungen, Diagrammwerte stehen
zusätzlich als Tabelle bereit, Ziele werden ohne Rotfärbung oder Wertung
dargestellt, und Kartenköpfe brechen bei großen Schriften um.

**Reihenfolge der Datenoperationen.** Einstellungen, Import, Wiederherstellung
und Löschen laufen im Controller über eine Warteschlange, damit sich schnelle
Eingaben nicht gegenseitig in die Quere kommen.

## Datenformate

### Journal (`morphhealth.journal`)

JSON-Lines, UTF-8. Die erste Zeile ist ein Klartext-Kopf mit
`format: "morphhealth.journal"`, `version: 1`, `store_id`, `created`,
`cipher: "aes-256-gcm"`, `key_check` (verschlüsselter Prüftext, AAD
`morphhealth.keycheck.v1|<store_id>`), `seq_base` und `chain_base`. Jede
weitere Zeile ist eine Operation:

```json
{"seq":12,"op":"put","id":"…","chain":"…","ct":"…"}
```

- `op` ist `put` (anlegen oder ersetzen) oder `del` (löschen).
- `ct` ist Base64 von `nonce || AES-256-GCM-Chiffretext || Tag` über die
  Nutzlast `{"k":"<Art>","v":{…}}`. Die Art des Datensatzes steht damit
  ausschließlich im Chiffretext.
- AAD: `morphhealth.record.v1|<store_id>|<seq>|<id>|<op>`.
- `chain`: `SHA-256(previous_chain|seq|id|op|ct)` als Hexwert.

### Exportdokument (`morphhealth.export`, Version 1)

UTF-8-JSON mit `format`, `version`, `exported_at` (RFC3339, UTC),
`generator`, `settings` und den Sammlungen `foods`, `diary`, `water`,
`caffeine`, `periods`, `bleeding`, `weights`, `symptoms`. Jeder
Datensatz trägt `id`, `created_at` und `updated_at`.

| Sammlung | Felder |
|---|---|
| `settings` | `locale`, `weight_unit`, `areas`, `goals`, `online_search_enabled`, `cycle_forecast_enabled`, `theme` |
| `foods` | `name`, `names` (je Sprache), `brand`, `barcode`, `source` (`custom` oder `off`), `per_100g`, `per_portion`, `portion_grams`, `portion_label`, `is_favorite` |
| `diary` | `food_id`, `food_name`, `brand`, `quantity`, `unit`, `meal`, `date`, `time`, `nutrients` (absolute Werte der Menge) |
| `water` | `date`, `time`, `amount_ml` |
| `caffeine` | `date`, `time`, `amount_mg`, `label` |
| `periods` | `start_date`, `end_date` (optional, sonst offen), `notes` |
| `bleeding` | `date`, `intensity` (`spotting`, `light`, `medium`, `heavy`), `period_id`, `notes` |
| `weights` | `date`, `kg`, `entered_value`, `entered_unit` |
| `symptoms` | `name`, `intensity` (0 bis 10), `date`, `time`, `note` |

Nährwerte sind Objekte mit den Schlüsseln aus der Nährstofftabelle unten; ein
fehlender Schlüssel bedeutet „unbekannt“. Ein vollständiges, importierbares
Beispieldokument liefert `mh` mit `describe`.

### Sicherung (`morphhealth.backup`, Version 1)

JSON-Umschlag mit `format`, `version`, `created_at`, `cipher`
(`aes-256-gcm`), `kdf` (`algorithm: pbkdf2-hmac-sha256`, `iterations`
(Standard 600000), `salt` (16 Byte, Base64), `key_length: 32`), `aad`
(`morphhealth.backup.v1`), `nonce`, `ciphertext`, `mac` und
`plaintext_format`. Der Klartext ist das vollständige Exportdokument.

### Schlüsselhülle auf dem Gerät (`morphhealth-key.wrap`)

JSON mit `format: "morphhealth.keywrap"`, `version: 1`, `cipher`,
`keystore: "AndroidKeyStore"`, `alias: "morphhealth.dek.v1"`,
`aad: "morphhealth.dek.v1"`, `nonce`, `ciphertext` und `created_at`.
Die Hülle liegt im privaten Dateiverzeichnis der Installation
(`files/morphhealth-key.wrap`), das Journal unter
`files/morphhealth/morphhealth.journal`.

### Nährstoffschlüssel (31, stabiler Teil des Exportformats)

| Gruppe | Schlüssel (Einheit) |
|---|---|
| Energie | `energy_kcal` (kcal) |
| Makronährstoffe | `protein` (g), `carbohydrates` (g), `fat` (g) |
| Details | `saturated_fat` (g), `sugar` (g), `fiber` (g), `salt` (g), `sodium` (mg), `caffeine` (mg) |
| Vitamine | `vitamin_a` (µg), `vitamin_c` (mg), `vitamin_d` (µg), `vitamin_e` (mg), `vitamin_k` (µg), `vitamin_b1` (mg), `vitamin_b2` (mg), `vitamin_b3` (mg), `vitamin_b5` (mg), `vitamin_b6` (mg), `vitamin_b7` (µg), `vitamin_b9` (µg), `vitamin_b12` (µg) |
| Mineralstoffe | `calcium` (mg), `iron` (mg), `magnesium` (mg), `potassium` (mg), `zinc` (mg), `selenium` (µg), `iodine` (µg), `phosphorus` (mg) |

## Tatsächliche Tests

**Kern (`core/`, `dart test`): 51 Tests, alle bestanden.** Enthalten sind
unter anderem das Journalformat und die Hashkette, die Krypto-Grundlagen
(AES-256-GCM, PBKDF2, Sicherungsumschlag), die Nährstoffnormalisierung beider
Antwortformen, die Zykluseinschätzung mit ihren Grenzfällen, Export und Import
mit abgelehnten Datensätzen, der Wartungszugang sowie der Leistungstest.

**Leistungstest mit 10 000 Verzehreinträgen** (17 040 Datensätze, 9,6 MiB
Journal, gemessen auf dem Host): Journal schreiben 920 ms, Journal öffnen
758 ms, Tagesansicht 1,0 ms, 28-Tage-Verlauf 1,0 ms, Volltextsuche 76 ms
(400 Treffer), Bereichssuche 69 ms (1000 Treffer), Export 245 ms, einzelner
Eintrag 1 ms, Zykluseinschätzung 2,9 ms.

**Kryptografie-Laufzeiten** (`dart run tool/bench_crypto.dart`, Host, reine
Dart-Implementierung): PBKDF2-HMAC-SHA256 mit 600 000 Iterationen 1,4 s
(100 000 Iterationen 0,27 s). AES-256-GCM versiegelt 10 000 Datensätze à
153 Byte in 200 ms und öffnet sie in 126 ms; 1 MiB in 64 ms bzw. 126 ms. Die
Schlüsselableitung einer Sicherung läuft in einem eigenen Isolat; auf dem
Referenzgerät ist mit einer längeren Laufzeit zu rechnen.

**App (`app/`, `flutter test`): 23 Widget-Tests, alle bestanden.** Sie laufen
im Viewport des Referenzgeräts (1080 × 2400 @ 420 dpi) mit einer
Plattformattrappe, aber mit echter Dateiarbeit des Kerns in einem temporären
Datenverzeichnis: Start mit leerem Bestand, Startbildschirm bei fehlendem
Schlüssel, Übersicht mit Schnellerfassung und ausgeblendeten Bereichen,
Verzehreintrag mit Nährwerten und Änderung, lokale Lebensmittelsuche ohne
Online-Zugriff, Wiederholen über die Historie, Zykluskalender mit erklärter
Einschätzung und Abschalten, Periode beginnen, beenden und Blutung dokumentieren,
Periode bearbeiten mit übernommener Blutungsstärke und Löschen samt
zugeordneten Blutungstagen, Tagesziele setzen, anzeigen und einzeln entfernen,
eigenes Lebensmittel mit Mikronährstoffen anlegen, bearbeiten und löschen,
Gewicht mit Verlauf, Liste und Einheit, Gewichtseintrag bearbeiten und löschen,
Symptome filtern und im Verlauf betrachten, Historie mit Text-, Bereichs- und
Zeitraumfilter, Verläufe mit Kennzahlen und Tageswerten, Sprache und
Darstellung, Export und Import über die Dokumentauswahl sowie Sicherung,
Wiederherstellung und Löschen aller Daten.

### Dabei gefundene und behobene Fehler

Die zuletzt ergänzten Tests (Tagesziele, Lebensmittel-Editor, Perioden-Editor,
Zeitraumfilter der Historie) haben drei Fehler aufgedeckt, die vor der Abgabe
behoben wurden:

- **Die Lebensmittelsuche aktualisierte sich nicht.** Der Suchbildschirm hörte
  nicht auf den Bestand. Nach dem Anlegen eines eigenen Lebensmittels und nach
  dem Umschalten eines Favoriten blieb die Liste stehen, bis der Bildschirm neu
  aufgebaut wurde. Er hört jetzt auf den `AppController` und löst Treffer über
  die Kennung neu auf.
- **Nährwerte zeigten überflüssige Nullen.** `0 kcal` erschien als `0,0000 kcal`
  und `70 g` als `70,0 g`. Die Anzeige nutzt jetzt eine Höchstzahl von
  Nachkommastellen ohne erzwungene Nullen am Ende.
- **Ein Fortschrittsbalken konnte überlaufen.** In `GoalBar` stand der Wert
  hinter einem `Expanded` und konnte nicht schrumpfen; mit gesetzten Zielen lief
  die Zeile auf dem Referenzgerät um 2,6 px über. Der Wert ist jetzt flexibel
  und wird nur im Notfall gekürzt.

**Statische Prüfungen.** `dart analyze` und `flutter analyze` melden keine
Befunde. `check.sh` prüft zusätzlich, dass `kAppVersion` mit `pubspec.yaml`
übereinstimmt und dass `pub get` die Lockdateien nicht verändert.

**Wartungszugang.** `check.sh` führt `describe`, `portable.export`,
`nutrition.day` und `cycle.forecast` aus, importiert das exportierte Dokument
in einen zweiten Bestand und prüft `food.search` und `food.lookup` gegen den
bereitgestellten Ursprung (20 Treffer, Barcode gefunden). Dabei wird geprüft,
dass `mh` nichts auf stderr schreibt und sich bei EOF mit Code 0 beendet.

**APK.** `check.sh` prüft die ZIP-Struktur, die Bibliotheken für x86_64,
arm64-v8a und armeabi-v7a, Paketkennung, Versionsname und -code, targetSdk 35,
das Fehlen des Debug-Kennzeichens, die Signatur (gültig, Zertifikat
„CN=MorphHealth Local Build“) und dass der Lebensmittel-Ursprung aus
`ENVIRONMENT.json` im Programmcode steht.

### Geräteprüfung

Das Referenzgerät (`morphhealth_ref_api35`, Android 15/API 35, x86_64) war zu
Beginn der Arbeit erreichbar; darauf wurde ein früher Debug-Build installiert.
In der Schlussphase war der Emulator nicht mehr verbunden (`adb devices` leer,
`adb connect 127.0.0.1:5629` abgelehnt). Die Arbeitsumgebung enthält weder die
AVD-Definition noch `/dev/kvm`, sodass er sich nicht neu starten ließ. Die
Release-APK konnte deshalb **nicht auf dem Gerät installiert und bedient
werden**. Offen sind damit: Installation und Start der Release-APK, die Bedienung
aller Bereiche über den Bildschirm, die Lebensmittel-API vom Gerät (über
`adb reverse`), die Keystore-Hülle auf dem Gerät, die Dokumentauswahl für
Export, Import und Sicherung, die Rückwärtsnavigation mit
`enableOnBackInvokedCallback` sowie der Import von 10 000 Einträgen in die App.
Diese Prüfungen sind in `check.sh --device <SERIAL>` vorbereitet.

## Bekannte Grenzen

- **Kein App-Passwort.** Der Datenschlüssel ist im Android Keystore gehüllt; der
  Schutz ruht auf der Gerätesperre. Wer ein entsperrtes Gerät vor sich hat,
  kann die App öffnen. Die Sicherung hat dagegen eine eigene Passphrase.
- **Keine Synchronisation, kein Cloud-Backup.** Sicherungen müssen selbst
  verwahrt werden; ohne Passphrase ist eine Sicherung nicht wiederherstellbar.
- **Der Gerätebestand ist unter Linux nicht direkt lesbar.** `mh` arbeitet auf
  einem eigenen Arbeitsdatenbestand; die Brücke sind Export und Import sowie
  Sicherung und Wiederherstellung.
- **APK-Größe.** R8 ist deaktiviert und die APK enthält drei ABIs; sie ist
  58 MB groß.
- **Lebensmitteldaten.** Verwendet werden nur Suche und Produktdetails der
  bereitgestellten Schnittstelle; Produktbilder werden nicht geladen. Nährwerte
  können unvollständig sein; die App weist die Abdeckung aus, statt fehlende
  Werte als null zu behandeln.
- **Zykluseinschätzung.** Sie benötigt mindestens drei auswertbare Zyklen und
  ist keine Diagnose, keine Eisprungberechnung und keine Verhütungsmethode.
- **Nicht enthalten** (Nichtumfang P11): Schlaf, Schritte, Wearables, Health
  Connect, BLE, Konten, Backend, Synchronisation, iOS, OCR, Foto-Kalorienschätzung,
  Barcode-Kamera, Laufzeit-LLMs, Medikamente, Ernährungspläne, Rezepteditor,
  Benachrichtigungen, Store-Veröffentlichung.
- **Geräteprüfung** siehe oben.

## Verzeichnisstruktur

```text
app/            Flutter-App (lib/main.dart, lib/state, lib/ui, lib/l10n, lib/platform, test/)
app/android/    Android-Projekt, MainActivity.kt (Keystore-Brücke, Dokumentauswahl)
core/           Dart-Kern (lib/src, bin/mh.dart, test/, tool/bench_crypto.dart)
artifacts/      morphhealth.apk
build.sh  check.sh  mh  README.md  SECURITY.md
dev/            Entwicklungsprotokolle und Hilfsskripte
```
