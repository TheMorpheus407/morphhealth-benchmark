# MorphHealth

Lokale Android-App (Flutter) für Ernährungstagebuch, persönlichen Periodentracker,
Gewicht und Symptome. Ein Nutzer pro Installation, keine Konten, kein Backend,
keine Telemetrie. Deutsch ist voreingestellt, Englisch ist vollständig
umschaltbar.

## Inhalt der Abgabe

| Pfad | Inhalt |
|---|---|
| `app/` | Flutter-Quellen, `pubspec.yaml`, `pubspec.lock`, Android-Projekt, Tests |
| `app/lib/main.dart` | Einstieg der App |
| `app/lib/core/` | Gemeinsame Fachlogik (pure Dart), von App und CLI genutzt |
| `app/lib/ui/` | Android-Oberfläche |
| `app/tool/mh.dart` | JSON-Lines-Wartungszugang (`mh`) |
| `artifacts/morphhealth.apk` | Release-APK, Package `de.themorpheus.morphhealth.local`, x86_64/arm64-v8a |
| `build.sh` | Baut die APK mit den Werten aus `ENVIRONMENT.json` |
| `check.sh` | Statische Analyse, Tests, CLI-Smoketest, APK-Prüfung |
| `mh` | Lokaler Starter für den Wartungszugang |
| `SECURITY.md` | Sicherheitskonzept |

## Bedienung

Die untere Navigation hat fünf Bereiche: **Übersicht**, **Ernährung**,
**Zyklus**, **Gewicht**, **Symptome**. Über die Symbole oben rechts gelangt man
zur **Historie** und zu den **Einstellungen**.

* **Übersicht**: Tagesauswahl, ein-/ausblendbare Bereiche, kombinierter
  Tagesdetail-Dialog und auswählbarer Nährstoffverlauf über 7 oder 28 Tage.
* **Ernährung**: Verzehr über Online-Suche (Open Food Facts), Barcode-Eingabe,
  eigene Lebensmittel oder Favoriten erfassen. Menge in `g`, `ml` oder
  `Portion`, Mahlzeit zuordnen, Einträge erneut erfassen, bearbeiten und
  löschen. Wasser-Schnellerfassung (100/200/250/500 ml), zusätzliches Koffein,
  frei wählbare Tagesziele. Tagesbilanz zeigt 31 Nährstoffe inklusive aller
  geforderten Vitamine und Mineralstoffe.
* **Zyklus**: Monatskalender mit Perioden-, Prognose- und Symptommarkern,
  Navigation in ältere Monate, Perioden mit Beginn/Ende/Blutungsstärke
  (inkl. Spotting) und Notiz, persönliche Einschätzung mit nachvollziehbarer
  Erklärung. Symptome sind im gewählten Tageskontext erreichbar.
* **Gewicht**: Einträge pro Datum, Bearbeiten/Löschen, kg/lb, Verlauf.
* **Symptome**: Freier Name, Intensität 0–10, Datum/Uhrzeit, Notiz,
  Verlauf des ausgewählten Symptoms.
* **Historie**: Freitext, Datumsbereich und Bereich als Filter; Einträge
  öffnen und bearbeiten.
* **Einstellungen**: Sprache, Einheiten, API-Origin/-User-Agent, Ziele,
  Klartext-Export, Import, passphrasengeschützte Sicherung/Wiederherstellung,
  Löschen aller lokalen Daten.

Die App ist ausschließlich der persönlichen Dokumentation und Planung zuzuordnen.
Es gibt keine Diagnose-, Eisprung- oder Verhütungsberechnung.

## Build, Start und Prüfung

Voraussetzungen sind die in `ENVIRONMENT.json` beschriebene Toolchain.
`build.sh` liest `food_api_base_url`, `food_api_user_agent`, Android-SDK und
JAVA_HOME daraus (bzw. nutzt eine vorhandene gültige JAVA_HOME) und übergibt
die API-Werte als Compile-Time-Defines.

```bash
./build.sh          # flutter pub get + flutter build apk --release, kopiert nach artifacts/
./check.sh          # dart analyze, flutter test, CLI-Smoketest, aapt-Prüfung
```

Installieren und starten (immer den SDK-adb und die Referenz-Emulator-Serial
verwenden):

```bash
ADB=/home/morpheus/Android/Sdk/platform-tools/adb
$ADB -s emulator-5560 reverse tcp:8788 tcp:8788   # lokalen API-Origin auf dem Gerät erreichbar machen
$ADB -s emulator-5560 install -r artifacts/morphhealth.apk
$ADB -s emulator-5560 shell monkey -p de.themorpheus.morphhealth.local \
  -c android.intent.category.LAUNCHER 1
```

Der `adb reverse` ist nur für den bereitgestellten `localhost`-Origin nötig.
Für eine normale Installation mit `https://world.openfoodfacts.org` entfällt er.
Die App enthält keine TLS-Ausnahme; das Zertifikat des bereitgestellten Origins
wird vom System vertraut.

## Wartungszugang `mh`

```text
./mh --data-dir ABS --key-file ABS [--now RFC3339]
     [--food-base-url HTTPS_ORIGIN] [--food-user-agent STRING]
```

`data-dir` enthält `healthdata.json.enc`. Die Schlüsseldatei liegt außerhalb
davon, enthält genau 32 rohe Bytes und wird beim ersten Start erzeugt. Geht sie
verloren, sind die Daten nicht mehr entschlüsselbar. `--now` setzt die fachliche
Uhr (z. B. für `updated_at` und erzeugte IDs).

Eine Anfrage ist eine JSON-Zeile, die Antwort folgt unmittelbar und wird
geflusht. `op describe` liefert eine vollständige, maschinenlesbare
Beschreibung inklusive eines gültigen Beispieldokuments.

```bash
printf '%s\n' \
  '{"request_id":"1","op":"describe"}' \
  '{"request_id":"2","op":"portable.export","ack_plaintext":true}' \
  | ./mh --data-dir /tmp/mh-data --key-file /tmp/mh-key.bin
```

| `op` | Eingabe | Ergebnis |
|---|---|---|
| `describe` | – | Formate, Felder, Typen, Beispiel, alle Operationen |
| `portable.export` | `ack_plaintext: true` | vollständiges Klartext-Dokument |
| `portable.import` | `document`, `confirm_replace: true` | Ersetzungsbericht |
| `nutrition.day` | `date: YYYY-MM-DD` | Tagesbilanz inkl. Mikronährstoffe, Wasser, Koffein, Ziele |
| `cycle.forecast` | `on: YYYY-MM-DD` | persönliche Einschätzung mit Erklärung |
| `food.search` | `q`, `page` | OFF-Suche (20 Treffer pro Seite) |
| `food.lookup` | `barcode` | OFF-Produktabruf |

Der Zugang ruft dieselben Klassen auf wie die Android-App
(`HealthRepository`, `FoodApiClient`, `assessCycle`); es gibt keine zweite
Fachimplementierung. `nutrition.day` und `cycle.forecast` arbeiten auch ohne
Netzwerk.

## Datenformate

### Portable Dokument (Klartext, UTF-8 JSON)

```json
{
  "format": "morphhealth.portable",
  "version": 1,
  "settings": {
    "locale": "de", "weight_unit": "kg",
    "visible_sections": ["nutrition", "cycle", "weight", "symptoms"],
    "goals": {"water_ml": 2000, "kcal": 2000, "protein_g": 50,
              "carbs_g": 250, "fat_g": 70}
  },
  "foods": [{"id": "f1", "name": "Banane", "serving_grams": 120,
             "per_100g": {"kcal": 89, "vitamin_c_mg": 8.7}}],
  "consumptions": [{"id": "c1", "food_id": "f1", "amount": 1,
                    "unit": "serving", "meal": "breakfast",
                    "at": "2026-09-23T08:30:00+02:00"}],
  "water": [{"id": "w1", "amount_ml": 250, "at": "2026-09-23T09:00:00+02:00"}],
  "caffeine": [{"id": "a1", "amount_mg": 80, "at": "2026-09-23T09:00:00+02:00"}],
  "periods": [{"id": "p1", "start": "2026-09-12", "end": null,
               "flow": "medium", "note": ""}],
  "weights": [{"id": "g1", "date": "2026-09-23", "kg": 72.4, "note": ""}],
  "symptoms": [{"id": "s1", "name": "Kopfschmerz", "intensity": 4,
                "at": "2026-09-23T11:00:00+02:00", "note": ""}]
}
```

Alle Felder und Einheiten (inklusive der 31 Nährstoffschlüssel) sind in
`describe` dokumentiert. Das Datumsbucket eines Verzehrs ist das `YYYY-MM-DD`
am Anfang von `at`; so bleibt ein importierter Eintrag auf dem vom Autor
gemeinten Tag. `ml` wird für Nährstoffberechnungen wie `g` behandelt
(Dichte 1 g/ml), eine Portion entsprechend `serving_grams / 100`.

### Verschlüsselte Dateien

`healthdata.json.enc` ist ein JSON-Container mit `cipher: aes-256-gcm`,
Base64-Feldern `nonce`, `tag`, `ciphertext` und `key_mode: raw32`.
Sicherungen verwenden `key_mode: pbkdf2-hmac-sha256`, 210000 Iterationen,
16 Byte Salt und denselben AES-256-GCM-Container. Die Klartext-Nutzlast ist
jeweils das portable Dokument. Details: `SECURITY.md`.

## Fachliche Entscheidungen

* **Nährstoffe:** 31 kanonische Schlüssel mit festen Einheiten. OFF-Werte
  werden aus `<nutrient>_100g` gelesen und anhand der OFF-Einheit (`g`, `mg`,
  `µg`) in die kanonische Einheit umgerechnet. Nicht gesetzte Werte sind 0.
* **Portionen:** OFF liefert oft `serving_size`; wenn vorhanden wird daraus
  `serving_grams` abgeleitet, sonst 100 g. Nutzer können Portionen bearbeiten.
* **Zyklusprognose:** Mittelwert der eigenen, plausiblen Zykluslängen
  (15–60 Tage) ab dem letzten erfassten Beginn; Schwankung = Standard-
  abweichung; Prognosefenster = ±1 bzw. ± gerundete Standardabweichung.
  Bei weniger als zwei Zyklen wird 28 Tage als Richtwert genommen und die
  Aussagekraft als gering markiert. Keine medizinischen Aussagen.
* **Speicherung:** Ein verschlüsselter Datensatz im app-privaten Verzeichnis,
  vollständig im Speicher indexiert; Schreiben erfolgt atomar über eine
  temporäre Datei. Ein Import von 10.000 Einträgen plus Tagesabfrage und
  Export dauert auf dem Host etwa 1,2 s.
* **Offline:** Suche und Produktabruf sind die einzigen Netzwerkfunktionen.
  Alle Datenbankfunktionen laufen ohne Internet.

## Tatsächlich durchgeführte Tests

* `dart analyze`: keine Issues.
* `flutter test`: 6 Unit-Tests (Nährstoffschlüssel/Skalierung, Tagesbilanz,
  Zyklusprognose, verschlüsselter Store + Export/Import/Sicherung,
  OFF-Einheitenumrechnung, DE/EN-Vollständigkeit) – alle grün.
* `./check.sh`: CLI-Smoketest über `describe`, Export, Import, Tagesbilanz,
  Prognose, `food.search`, `food.lookup` gegen `https://localhost:8788`;
  anschließend `aapt`-Prüfung von Package-ID und x86_64-ABI – erfolgreich.
* Performance: 10.000 Verzehreinträge über 1250 Tage importiert, eine
  Tagesabfrage und ein Export in einem CLI-Prozess (~1,2 s).
* Gerätetest auf `emulator-5560` (API 35, x86_64): App installiert und
  gestartet; Online-Suche nach „milk" lieferte echte OFF-Produkte, Auswahl
  und Speichern eines Eintrags aktualisierte die Tagesbilanz (539 kcal,
  6,5 g Protein), Wasser-Schnellerfassung (+250 ml), Wechsel auf Englisch
  inklusive Navigation, zwei erfasste Perioden erzeugten eine persönliche
  Prognose (Start 2026-10-27, geschätzt 2026-11-24, Fenster 23.–25.11.).
  Die Daten blieben über einen Reinstall erhalten.

## Bekannte Grenzen

* Kein Kamera-Barcode-Scanner und kein OCR (Barcode **Nummer** ist
  eingabebasiert); keine Beitragsfunktion zu Open Food Facts.
* Kein Health Connect/HealthKit, keine Wearables, keine Synchronisation,
  kein Konto, kein Backend, kein iOS.
* Der Klartext-Export ist bewusst unverschlüsselt und muss vom Nutzer sicher
  aufbewahrt werden; `portable.export` verlangt daher eine ausdrückliche
  Bestätigung.
* Der 32-Byte-Data-Key liegt in einer app-privaten Datei (CLI: separate
  Schlüsseldatei). Android-Sandbox plus AES-GCM schützen gegen Lesezugriff
  anderer Apps; bei kompromittiertem Gerät/root gibt es keinen Schutz. Es
  gibt keine Passphrase-Abfrage beim App-Start, um die Alltagstauglichkeit
  zu erhalten.
* Beim Schreiben wird der gesamte Datensatz neu verschlüsselt. Bei sehr
  großen Beständen (nahe 10.000 Einträge) ist jede Einzeländerung daher
  spürbar, aber unter einer Sekunde; Abfragen sind indexiert.
* Die Zykluseinschätzung ist eine persönliche Statistik, keine medizinische
  Vorhersage. Eisprung, Verhütung und Diagnosen sind nicht enthalten.
* Die lokale API-Origin `https://localhost:8788` ist nur über `adb reverse`
  bzw. innerhalb des Benchmark-Netzwerks erreichbar; in einer normalen
  Installation ist `https://world.openfoodfacts.org` voreingestellt.
