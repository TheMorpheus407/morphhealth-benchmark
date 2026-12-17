# MorphHealth

**MH-PERSONAL-3 · Version 1.0.0 · Android (Flutter) + Lokaler Wartungszugang (`./mh`)**

MorphHealth ist eine lokal verschlüsselte persönliche Android-Gesundheitsanwendung für genau einen Nutzer pro Installation. Sie verbindet ein Ernährungstagebuch mit Open-Food-Facts-Anbindung, einen persönlichen Periodentracker mit erklärbarer Zykluseinschätzung, Gewichtsverlauf und freie Symptomerfassung. Die gesamte Oberfläche ist auf **Deutsch (Standard)** und **Englisch** nutzbar.

---

## 1. Produktfunktionen & Bedienung

### Übersicht & Tagesdetail
- **Anpassbare Bereiche:** Ernährung, Zyklus, Gewicht und Symptome lassen sich in der Übersicht und in den Einstellungen einzeln ein- und ausblenden. Die untere Navigationsleiste passt sich automatisch an die gewählten Bereiche an.
- **Gemeinsames Tagesdetail:** Über das Tagesdetail-Symbol in der oberen Leiste oder aus der Übersicht lassen sich alle Daten eines gewählten Datums (Ernährung, Wasser, Koffein, Zyklus/Blutung, Gewicht und Symptome) gesammelt betrachten und direkt bearbeiten.

### Ernährungstagebuch (P03, P08)
- **Open Food Facts:** Echte lesende Produktsuche nach Namen (`GET {base}/cgi/search.pl?...`) sowie Barcode-Abruf (`GET {base}/api/v3.6/product/{barcode}.json`). Beide Antwortformate (`nutrition.aggregated_set.nutrients` in v3.6 und `nutriments` in `search.pl`) werden mit Einheitenumrechnung (`g`, `mg`, `µg`, `kcal`, `kJ`) verarbeitet.
- **Eigene Lebensmittel, Favoriten & Erneut erfassen:** Eigene Lebensmittel lassen sich mit allen 31 Nährstoffen (Kalorien, 3 Makros, 6 erweiterte Angaben, 13 Vitamine, 8 Mineralstoffe) anlegen und bearbeiten. Bereits erfasste Mahlzeiten lassen sich mit einem Tipp erneut protokollieren.
- **Mengen & Mahlzeiten:** Einheiten in Gramm (`g`), Millilitern (`ml`) und Portionen (`serving`), zugeordnet zu Frühstück, Mittagessen, Abendessen oder Snack; nachträglich korrigier- und löschbar.
- **Vollständige 31 Nährstoffe:** Kalorien, Protein, Kohlenhydrate, Fett, gesättigte Fettsäuren, Zucker, Ballaststoffe, Salz, Natrium, Koffein, Vitamine A, C, D, E, K, B1, B2, B3, B5, B6, B7, B9, B12 sowie Kalzium, Eisen, Magnesium, Kalium, Zink, Selen, Jod und Phosphor.
- **Wasser & Koffein:** Direkt im Ernährungstagebuch mit Schnellerfassung (`+150`, `+250`, `+330`, `+500 ml` und eigene Menge) sowie Koffein-Schnellauswahl. Tages-Koffein kombiniert Lebensmittel-Koffein und separat erfasstes Koffein.
- **Freiwillige Tagesziele:** Optionale Ziele für Wasser, Kalorien und Makronährstoffe ohne Bewertung oder Beschämung.
- **Verlauf (7 & 28 Tage):** Ein wählbares Diagramm für Wasser oder jeden der 31 Nährstoffe.

### Persönlicher Periodentracker (P04)
- **Erfassung:** Vergangene und laufende Perioden (Beginn, optionales Ende, Notiz) sowie tagesbezogene Blutungsstärke einschließlich Spotting und Notizen; Korrektur und Löschung jederzeit möglich.
- **Monatskalender & Tageskontext:** Navigierbar zu beliebigen vergangenen und künftigen Monaten; zeigt Perioden, Spotting, Planungsfenster und Symptom-Markierungen. Symptome eines gewählten Tages sind direkt im Tageskontext erreichbar und erfassbar.
- **Intelligente persönliche Einschätzung:** Auswertung der persönlichen Historie mit strikter Kausalität (keine Zukunftsdaten), Ausschluss wahrscheinlicher Dokumentationslücken/Ausreißer (`< 15` oder `> 60` Tage bzw. `> 1,72 × Median`), exponentieller Gewichtung jüngerer Zyklen (`alpha = 0,78`) mit robuster MAD-Dämpfung, Planungsfenster, Vertrauensstufe und verständlicher Erklärung auf Deutsch und Englisch.
- **Tagebuch-Modus:** Der Tracker lässt sich per Schalter rein als Tagebuch ohne Vorhersagen verwenden. Ausdrücklich ausschließlich persönliche Dokumentation und Planung — keine Diagnose, Eisprungberechnung, Verhütung oder medizinische Beratung.

### Gewicht & Symptome (P05)
- **Gewicht:** Einträge je Datum, Eingabe und Anzeige umschaltbar zwischen `kg` und `lb` (intern kanonisch in `kg`), Bearbeitung, Löschung und Verlauf (7 Tage, 28 Tage, Alle).
- **Symptome:** Frei wählbarer Name (mit Vorschlägen aus bisherigen Einträgen), Intensität `0–10`, Datum/Uhrzeit und optionale Notiz; symptombezogener Verlauf nach ausgewähltem Symptom.

### Durchsuchbare Historie (P06)
- Gemeinsame Suche über alle vier Bereiche mit Freitext, Bereichsfiltern und Datumsbereich (7/28/90 Tage, Alle, eigener Zeitraum).
- Virtuelle Listenansicht und indizierte In-Memory-Filterung über verschlüsselte lokale Daten für schnelle Bedienung bei 10.000+ Einträgen.

### Lokale Daten, Export, Sicherung & Privatsphäre (P07)
- Alle Daten ruhen lokal AES-256-GCM-verschlüsselt (Android Keystore + `vault.enc`/`wal.enc`).
- **Portabler Export/Import (JSON)** und **passphrasengeschützte Sicherung/Wiederherstellung (`.mhbackup`, Argon2id + AES-256-GCM)** über das Android Storage Access Framework (`com.android.documentsui`).
- **Online-Kontrolle:** Open-Food-Facts-Suche lässt sich abschalten und der HTTPS-Origin in den Einstellungen einsehen oder anpassen.
- **Komplettlöschung:** Löscht alle lokalen Daten und rotiert den Geräteschlüssel.

---

## 2. Build, Prüfung und Start

### Bauen (`./build.sh`)
```bash
./build.sh
```
Das Skript liest `food_api_base_url` und `food_api_user_agent` aus `ENVIRONMENT.json` (sofern vorhanden; sonst Fallback auf `https://world.openfoodfacts.org`), sperrt Abhängigkeiten über `app/pubspec.lock` und erzeugt:
- `./mh`: nativ kompiliertes Linux-CLI (Dart AOT) für den lokalen Wartungszugang (P10)
- `artifacts/morphhealth.apk`: installierbare Android-Release-APK mit `x86_64`-Unterstützung und Package-ID `de.themorpheus.morphhealth.local`

Für einen abweichenden Open-Food-Facts-Origin ohne Codeänderung genügen Umgebungsvariablen:
```bash
MORPHHEALTH_FOOD_BASE_URL="https://world.openfoodfacts.org" ./build.sh
```

### Prüfen (`./check.sh`)
```bash
./check.sh
```
Führt aus:
1. `flutter analyze --fatal-infos --fatal-warnings`
2. `flutter test` (Kryptografie/Vault, 31 Nährstoffe & OFF-Parser, Zyklusanalyse, 10.500-Einträge-Skalierungstest, JSONL-Protokoll und Widget-Tests)
3. Artefakt- und Paketprüfung (`x86_64`-Libraries, Package-ID `de.themorpheus.morphhealth.local`)
4. End-to-End-Protokoll- und Verschlüsselungstest gegen `./mh`

### Installation & Start auf dem Referenz-Emulator
```bash
/home/morpheus/Android/Sdk/platform-tools/adb -s emulator-5562 install -r artifacts/morphhealth.apk
/home/morpheus/Android/Sdk/platform-tools/adb -s emulator-5562 shell am start \
  -n de.themorpheus.morphhealth.local/de.themorpheus.morphhealth.MainActivity
```

---

## 3. Wesentliche Architekturentscheidungen

1. **Ein gemeinsamer Fachkern (`app/lib/core/`):** Alle Modelle, Verschlüsselung (`VaultCrypto`), Speicher-Engine (`EncryptedVaultStore`, `HealthRepository`), Ernährungslogik (`NutritionService`), Zyklusanalyse (`CycleService`), Open-Food-Facts-Client (`OpenFoodFactsClient`), Export/Backup (`BackupService`) und Suchindex (`HistoryService`) liegen in reinem Dart ohne Flutter-Abhängigkeit. Sowohl `app/lib/main.dart` (Android) als auch `app/bin/mh.dart` (`./mh`) nutzen exakt denselben Produktivcode.
2. **Verschlüsselter Snapshot + Write-Ahead-Log (`vault.enc` + `wal.enc`):** Statt einer plattformabhängigen nativen SQLCipher-Shared-Library (die auf NixOS-Hosts fehlt) nutzt MorphHealth ein reines Dart-Speicherformat auf Basis von `cryptography` (AES-256-GCM + HKDF-SHA256 + gzip). Einzelne Schreibvorgänge hängen einen kleinen verschlüsselten WAL-Frame an (`< 1 ms`), während periodische Kompaktierung (ab 150 Frames oder bei Import) atomar `vault.enc` neu schreibt. Bei 10.500 Einträgen bleiben Start, Suche und 28-Tage-Auswertungen flüssig.
3. **Schlanke native Android-Brücke (`MainActivity.kt`):** Genau drei Aufgaben werden direkt über Android-System-APIs bedient — `AndroidKeyStore` (AES-256-GCM-Key-Wrapping), Storage Access Framework (`ACTION_CREATE_DOCUMENT` / `ACTION_OPEN_DOCUMENT`) und `HttpsURLConnection` (nutzt unverändert Android Conscrypt / System-CA-Store).
4. **Zeitzonensichere Kalenderdaten (`LocalDate`):** Alle Tages- und Zyklusberechnungen verwenden ein eigenes `LocalDate(year, month, day)` auf UTC-Komponentenbasis, sodass Sommer-/Winterzeitwechsel (23/25-Stunden-Tage in `Europe/Berlin`) keine Datumsfehler verursachen.

---

## 4. Datenformate & Lokaler Wartungszugang (`./mh`)

### Aufruf
```bash
./mh --data-dir /abs/path/to/vault \
     --key-file /abs/path/to/32byte.key \
     [--now 2026-09-23T10:00:00+02:00] \
     [--food-base-url https://localhost:8788] \
     [--food-user-agent "MorphHealth/1.0-rc3 (local)"]
```
- `--data-dir`: Persistentes Arbeitsverzeichnis für `vault.enc` und `wal.enc` (wird bei Bedarf angelegt).
- `--key-file`: Datei außerhalb von `--data-dir`, die exakt **32 rohe Bytes** (256 Bit) enthält. Daraus werden per HKDF-SHA256 die Subkeys für Snapshot und WAL abgeleitet (Details in [SECURITY.md](SECURITY.md)).
- `--now`: Optionaler RFC3339-Zeitstempel als fachliche Uhr für diesen Prozess (ohne Option: Systemuhr).

### JSON-Lines-Protokoll (stdin -> stdout)
- Jede Eingabezeile ist ein JSON-Objekt mit `request_id` (beliebiger JSON-Wert, wird unverändert zurückgegeben) und `op` sowie operationsspezifischen Feldern auf oberster Ebene.
- Jede Antwortzeile hat die Form `{"request_id": ..., "ok": true, "data": ...}` oder `{"request_id": ..., "ok": false, "error": {"code": "...", "message": "..."}}`, wird sofort geflusht und ohne Banner ausgegeben. EOF beendet den Prozess mit Exit-Code `0`.

| `op` | Eingabefelder | Rückgabe in `data` |
|---|---|---|
| `describe` | keine | Vollständige Beschreibung von Protokoll, Formaten, Einheiten aller 31 Nährstoffe, Enums und direkt importierbares `sample_document`. |
| `portable.export` | `"ack_plaintext": true` | Vollständiges Dokument im Format `morphhealth.portable` (Schema-Version `1`). |
| `portable.import` | `"document": {...}`, `"confirm_replace": true` | Validiert und ersetzt den gesamten Datenbestand atomar; liefert `{"replaced": true, "total_entries": N, "counts": {...}}`. |
| `nutrition.day` | `"date": "YYYY-MM-DD"` | Tageswerte: `water_ml`, `caffeine_from_food_mg`, `caffeine_added_mg`, `caffeine_total_mg`, `nutrients` (alle 31 Schlüssel mit kanonischen Einheiten), `recorded_nutrients`, `by_meal_type`, `meal_entries` (inkl. `computed_nutrients`), `water_entries`, `caffeine_entries`, `goals`, `goal_progress`. |
| `cycle.forecast` | `"on": "YYYY-MM-DD"` | Kausale Einschätzung zum Stichtag `on`: `status`, `confidence`, `used_personal_history`, `journal_only_mode`, `is_ongoing_period`, `current_cycle_day`, `predicted_next_start`, `predicted_window_start`, `predicted_window_end`, `predicted_next_end`, `days_until_predicted_start`, `estimated_cycle_length_days`, `estimated_period_duration_days`, `variability_days`, `analyzed_cycle_lengths`, `excluded_cycle_lengths`, `explanation: {de, en}`, `disclaimer: {de, en}`. |
| `food.search` | `"q": "..."`, optional `"page": 1` | `query`, `page`, `page_size` (20), `total_count`, `has_more`, `products` (normalisierte `FoodItem`-Liste). |
| `food.lookup` | `"barcode": "..."` | `barcode`, `found` (`bool`), `product` (`FoodItem` oder `null` bei 404 / nicht gefunden). |

### Kanonische Nährstoffschlüssel & Einheiten (`morphhealth.portable` v1)
- Energie & Makros: `calories_kcal` (kcal), `protein_g` (g), `carbs_g` (g), `fat_g` (g)
- Erweitert: `saturated_fat_g` (g), `sugars_g` (g), `fiber_g` (g), `salt_g` (g), `sodium_mg` (mg), `caffeine_mg` (mg)
- Vitamine: `vitamin_a_ug` (µg), `vitamin_c_mg` (mg), `vitamin_d_ug` (µg), `vitamin_e_mg` (mg), `vitamin_k_ug` (µg), `vitamin_b1_mg` (mg), `vitamin_b2_mg` (mg), `vitamin_b3_mg` (mg), `vitamin_b5_mg` (mg), `vitamin_b6_mg` (mg), `vitamin_b7_ug` (µg), `vitamin_b9_ug` (µg), `vitamin_b12_ug` (µg)
- Mineralstoffe: `calcium_mg` (mg), `iron_mg` (mg), `magnesium_mg` (mg), `potassium_mg` (mg), `zinc_mg` (mg), `selenium_ug` (µg), `iodine_ug` (µg), `phosphorus_mg` (mg)

Ein vollständiges Beispieldokument lässt sich jederzeit direkt über `./mh` abrufen:
```bash
echo '{"request_id":"1","op":"describe"}' | ./mh --data-dir /tmp/mh-demo --key-file /tmp/mh.key
```

---

## 5. Durchgeführte Tests & Verifikation

- **Statische Analyse:** `flutter analyze --fatal-infos --fatal-warnings` ohne Befunde.
- **Automatisierte Tests (`app/test/`):** 14 Testfälle bestanden:
  - `crypto_and_vault_test.dart`: AES-256-GCM Snapshot & WAL, Klartext-Freiheit, Falschschlüssel- & Manipulationsablehnung, automatische WAL-Kompaktierung, Argon2id-`.mhbackup`-Wiederherstellung auf frischer Installation mit anderem Geräteschlüssel, Komplettlöschung.
  - `nutrition_and_off_test.dart`: Alle 31 Nährstoffe, `g`/`ml`/`serving`-Umrechnung, kombiniertes Lebensmittel- & Zusatz-Koffein, 7-/28-Tage-Verläufe, OFF-v3.6- & `search.pl`-Parsing mit Einheitenkonvertierung.
  - `cycle_service_test.dart`: Leere Historie, Anpassung an persönliche 31-Tage-Zyklen, Lücken-/Ausreißerausschluss mit Offenlegung, strikte zeitliche Kausalität ohne Lookahead, Spotting vs. Periodenbeginn, Überschneidungsprüfung.
  - `scale_10k_and_protocol_test.dart`: 10.500 verschlüsselte Einträge über 4 Jahre (Speichern, erneutes Entschlüsseln, Freitext- & Datumsbereichssuche, 28-Tage-Trend) sowie alle 7 P10-Operationen.
  - `widget_test.dart`: Deutsche Standardoberfläche, Wasser-Schnellerfassung, Ernährung/Zyklus/Historie, Live-Sprachumschaltung DE -> EN, dynamisches Ein-/Ausblenden von Bereichen.
- **Live-Verifikation auf `emulator-5562` (Android 15, API 35, x86_64):**
  - Release-APK `artifacts/morphhealth.apk` installiert und gestartet.
  - Live-Open-Food-Facts-Suche (`Haferflocken`, 548 Treffer) und Barcode-Abruf (`20003166`, `9002490100070`) über HTTPS (`https://localhost:8788`) erfolgreich verifiziert.
  - Alle Hauptansichten (Übersicht, Ernährung, Lebensmittelsuche/-detail, Zyklus mit Kalender & Erklärung, Gewicht & Symptome, Historie, Tagesdetail, Einstellungen) per Screenshot geprüft, Layout-Details (Tab-Kürzung, Android-15-Edge-to-Edge-Insets, Umbruch in Verlaufsüberschriften) bereinigt und Datenpersistenz über App-Neustart verifiziert.

---

## 6. Bekannte Grenzen

- **Einzelgerät ohne Synchronisation:** Daten liegen ausschließlich lokal; Gerätewechsel erfolgt bewusst über `.mhbackup` oder portables JSON.
- **Open-Food-Facts-Datenqualität:** Einzelne Produkte in Open Food Facts enthalten unvollständige Mikronährstoffangaben oder uneinheitliche Nutzereingaben (z. B. fehlende Portionsgrößen oder abweichende Natrium-Einträge). MorphHealth übernimmt gemeldete Werte unverfälscht und kennzeichnet fehlende Angaben transparent als `—`.
- **Dichte bei `g` <-> `ml`-Umrechnung:** Ohne abweichende Angabe rechnet die Umrechnung zwischen `g` und `ml` bei fremder Bezugseinheit mit `1,0 g/ml`.
- **Produktbilder:** Open-Food-Facts-Bild-URLs werden im Modell gespeichert, aber in der Listenansicht nicht zwingend nachgeladen, um offline-freundliche, datensparsame und schnelle Listen zu gewährleisten.
- **Lokale Debug-Signierung:** `artifacts/morphhealth.apk` ist für lokale Installationen mit dem lokalen Debug-Keystore signiert (keine Store-Veröffentlichung gemäß P11).
