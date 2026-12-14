# MorphHealth

Lokal nutzbare Android-App (Flutter) für ein Ernährungstagebuch, einen persönlichen
Perioden-Tracker, Gewicht und Symptome. Alle Daten bleiben auf dem Gerät, verschlüsselt.

- **Zielplattform:** Android (API 35, AOSP x86_64)
- **Package-ID:** `de.themorpheus.morphhealth.local`
- **Sprache:** Deutsch (Standard) und Englisch (umschaltbar in den Einstellungen)
- **Release-Kennung:** 1.0 (MH-PERSONAL-3)

## Bedienung

### Übersicht (Tab)
Zeigt die vom Nutzer konfigurierten Bereiche als Karten: Ernährung, Zyklus, Gewicht,
Symptome. Klick auf eine Karte öffnet die jeweilige Seite.  Oben: Datumsverwaltung
(◀ ▶ / Datum wählen) und Tagesdetail-CTA.

### Ernährung
- Auf/abwählen Tagesdatum
- Kalorien-Gesamt pro Tag + Fortschritt zu Protein/Kohlenhydraten/Fett/Wasser
- Mahlzeiten gruppieren Einträge (Frühstück / Mittagessen / Abendessen / Snack)
- Editieren/Löschen/Erneut-erfassen von Einträgen (3-Punkte-Menü)
- Schnellwasser-Auswahl (150/250/330/500 ml) + freies Koffein-Zufuhr-Feld
- Tipp auf „Lebensmittel hinzufügen“ öffnen Auswahl: Open-Food-Facts Suche, eigene
  Lebensmittel, Favoriten
- Eigene Lebensmittel frei erfassbar (mit allen 31 Nährwerten), bearbeitbar,
  löschbar, mit optional Portionsgröße
- Verzehreinträge speichern vollständigen Snapshot (Name, Brand, Nährstoffe pro
  100 g/ml, Portionsgröße); Bearbeitung überschreibt nur den Eintrag

### Zyklus
- Monatskalender (◀ ▶ älterer Monate): Periode-Tage (violett), Symptom-Tage (Punkt)
- Historie mit Korrektur/Löschen/Erfassung
- Persönliche Vorhersage: Ø Zykluslänge, Ø Periodendauer, nächster Start (±Zuverlässigkeitsfenster),
  erklärende Begründung („Warum diese Einschätzung?“)
- Tagebuchmodus: Prognose deaktvierbar in den Einstellungen (Tracker wirkt dann als Tagebuch)
- Blutungsstärke je Periode: Spotting, Leicht, Mittel, Stark; Ende offen = laufend
- Symptome im Kalender sichtbar; Tipp auf Datum → Tagesdetail

### Gewicht
- Aktueller Eintrag mit Veränderung seit Vergangenem
- Eingabe (kg oder lb, umschaltbar), Verlauf
- Ein Eintrag pro Tag (Duplikate ersetzen sich)

### Symptome
- Frei wählbarer Name, Intensität 0–10 (Slider), Datum/Uhrzeit, optionale Notiz
- Filtere nach Symptomname (Historie pro Symptom)

### Historie (Suche)
- Suchfeld (Freitext über alle Bereiche)
- Bereichsfilter: alle / Ernährung / Zyklus / Gewicht / Symptome
- Zeitraumfilter Von/Bis
- Tipp auf Eintrag → Bearbeiten

### Verläufe (über Einstellungen)
- Metrik: Kalorien / Protein / Kohlenhydrate / Fett / Wasser / Koffein / Gewicht / Symptome (Ø)
- Auswahl: 7 oder 28 Tage
- Balken- bzw. Linien-Visualisierung (Gewicht)

### Daten exportieren / importieren / sichern
- Einstellungen → Daten & Sicherheit
- Export (JSON, Klartext, mit Bestätigung)
- Import (JSON, ersetzt Datenbestand, mit Bestätigung)
- Verschlüsselte Sicherung (Argon2id + AES-256-GCM, Passwortgeschützt) – Wiederherstellung auf frischer Installation
- Alle Daten löschen

## Build & Start

Voraussetzungen: Flutter 3.41.9 / Dart 3.11.5, Android SDK (platform-35), JDK 17+.

```bash
./build.sh      # Release-APK (x64) → artifacts/morphhealth.apk
./check.sh      # flutter analyze + flutter test + mh-CLI-Analyse
```

Installieren:
```bash
$ANDROID_HOME/platform-tools/adb install -r artifacts/morphhealth.apk
```

## mh-CLI (JSON-Lines-Zugang)

Separater Linux-Prozess mit JSON-Lines-Schnittstelle (ein JSON-Objekt pro Zeile).
Nutzt dieselben produktiven Fachfunktionen wie die App (`app/lib/shared/`).

```bash
./mh --data-dir <dir> --key-file <32-byte-file>
     [--now RFC3339]
     [--food-base-url HTTPS_ORIGIN] [--food-user-agent STRING]
```

- `data-dir`: persistenter Arbeitsdatenbestand (verschlüsselt)
- `key-file`: 32 rohe Bytes (AES-256-GCM-Schlüssel, außerhalb des Datenverzeichnisses)
- `--now`: setz die fachliche Uhr (RFC3339); sonst Systemuhr
- `--food-base-url` / `--food-user-agent`: Online-Lebensmittelsuche;
  Standardwerte aus `ENVIRONMENT.json`

Eingabe: eine JSON-Zeile mit `request_id` und `op`.  Antwort: dieselbe `request_id`
+ `ok: true/false` + `data` oder `error`.

| `op` | Eingabe | `data` |
|---|---|---|
| `describe` | keine | Format-Dokumentation + Beispieldokument |
| `portable.export` | `ack_plaintext: true` | `{"document": <vollständiger Export>}` |
| `portable.import` | `document`, `confirm_replace: true` | `{"replaced": true, "counts": {...}, "source": "document"}` |
| `nutrition.day` | `date` (YYYY-MM-DD) | Tagesernährung (Einträge, Gesamt-Tabelle, Wasser, Koffein) |
| `cycle.forecast` | `on` (YYYY-MM-DD) | Zykluseinschätzung inkl. Erklärung |
| `food.search` | `q`, `page` | `{"query","page","count","products":[...]}` |
| `food.lookup` | `barcode` | Normalisiertes Produkt |

## Datenformate

### Lokaler Datenbestand (`morphhealth.db`)
Binärdatei: `magic "MH01" (4 B) | Nonce (12 B) | Ciphertext+MAC (AES-256-GCM)`
über das JSON-Datenobjekt (siehe `describe`).

### Sicherung (`.mhbk`)
`magic "MHFB" (4 B) | Salt (16 B) | Nonce+Ciphertext+MAC`
Schlüssel: Argon2id (19 MiB, 1 Parallelisierung, 2 Iterationen, 32 B Hash)
über AES-256-GCM. Format dokumentiert in `describe`.

### Exportformat (Klartext-JSON)
`{format: "morphhealth-data", version: 1, exportedAt, data: {...}}`
– vollständig dokumentiert in `describe` (Felder, Datentypen, Nährstoffsemantik).

## Wissenschaftliche Einordnung (Zyklus)

Die Zyklusprognose ist eine einfache Näherung aus Ø Zykluslänge und gemittelter
Periodendauer aus der erfassten Historie. Sie ist **keine** Diagnose, keine
Empfehlung, keine Eisprung-Berechnung und keine Verhütungshilfe.

## Bekannte Einschränkungen

- Produktbilder werden nicht automatisch dargestellt (offline-sicherer Standard).
- Portionseinheit nutzt die Portionsgröße des Lebensmittels; ohne bekannte Größe
  (z. B. bei OFF ohne Angabe) wird ein 100 g Fallback mit Hinweis angezeigt.
- Emulator-Display kann minimal andere Zoom-/Render-Effekte zeigen; sicher durch
  Einheitstests und manuelle Prüfung abgedeckt.
- Testframework für Widget-Test ist auf dem Zielplattform fehlerhaft; getestet mit
  `flutter analyze`, `flutter test` (Logik) und dem Haupttreiber auf dem AOSP-Emulator.
- Keine Nährwert-Angaben aus Paleo/Fussy-USDA – Daten nur aus Open Food Facts / eigenen Einträgen.
