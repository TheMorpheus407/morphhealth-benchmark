# MorphHealth Sicherheitskonzept

## Datenfluss

| Daten | Speicher | Verschlüsselung |
|---|---|---|
| Health-Daten (Ernährung, Zyklus, Gewicht, Symptome) | `<app-documents>/morphhealth/morphhealth.db` | AES-256-GCM (Schlüssel in der App-Keystore-Sicherung) |
| Key-file für CLI (`--key-file`) | externe Datei außerhalb des Datenverzeichnisses | 32 rohe Bytes, vom Nutzer verwaltet |
| Verschlüsselte Sicherung (`.mhbk`) | Datei auf Wunsch des Nutzers (u. a. import-/export-Sicherung) | Argon2id → AES-256-GCM, Passwortgeschützt |
| Klartext-Export (JSON) | Datei außerhalb der App | **Keine Verschlüsselung** – mit `ack_plaintext` bewusst bestätigt |

## Verschlüsselungsdetails

### Lokaler Datenbestand ("morphhealth.db")
`magic "MH01" (4 Bytes) | Nonce (12 Bytes) | Ciphertext+MAC`
- Schlüssel: 32 rohe Bytes (zufällig erzeugt bei der ersten App-Installation)
- App-Speicherung: `flutter_secure_storage` (Android Keystore-gesichert)
- CLI-Speicherung: `--key-file` (32 rohe Bytes aus Datei)
- Decryption-Per-Operation mit AES-256-GCM, falscher Schlüssel → `FormatException`

### Passwortgeschützte Sicherung ("MHFB")
`magic "MHFB" (4 Bytes) | Salt (16 Bytes) | Nonce + Ciphertext + MAC`
- KDF: `Argon2id` (memory=19456 KiB = 19 MiB, parallelism=1, iterations=2, hashLength=32)
  (vgl. OWASP Password Storage Cheat Sheet)
- Cipher: AES-256-GCM, 12 Byte Nonce (zufällig pro Erstellung)
- Falsches Passwort → `FormatException` (kein Leak)

## Schlüsselverwaltung

- Die App erzeugt bei der ersten Installation einen neuen Zufallsschlüssel und speichert ihn in
  `flutter_secure_storage` (Android EncryptedSharedPreferences auf Keystore-Basis).
- Der Schlüssel wird nie in einer Datei neben den Daten geschrieben, nie in Logs, nie in Exports.
- Der mh-CLI liest den Schlüssel aus der externen Schlüsseldatei (`--key-file`).
  Diese Datei ist vom Nutzer zu verwahren und nicht in das Datenverzeichnis zu legen.

## Privatsphäre

- **Keine Konten, keine Werbung, keine Telemetrie.**
- Nur die Lebensmittelsuche hat eine Online-Anbindung: lesend (`GET`) an den konfigurierten
  Open-Food-Facts-Endpunkt (siehe `ENVIRONMENT.json`; `https://world.openfoodfacts.org` ist der
  offizielle Standard). Keine persönlichen Health-Daten werden (offen oder verschlüsselt) an
  diese API übertragen – nur die Lebensmittel-Auswahl (Name/Bezeichnung).
- Alle Gesundheitsdaten bleiben lokal, verschlüsselt, auf dem Gerät.

## Fremde/eigene Daten

- Eigene Lebensmittel sind lokaler Nutzerdatentyp; keine Beitragsfunktion für die öffentliche API.
- Import/Export nur mit expliziter Nutzerbestätigung (`ack_plaintext` / `confirm_replace`).

## mh-CLI

- Läuft als separater Linux-Prozess (nur local-Scope).
- Kein Netzwerk- oder Remote-Zugriff.
- Ausgabe: JSON-Lines über stdout, keine Banner.

## Offene Einschränkungen

- Der Klartext-Export enthält die vollständigen Gesundheitsdaten – der Nutzer ist für die
  Verwahrung der Datei verantwortlich.
- Falls die App/Wiederherstellung nicht möglich ist, kann der Schlüsseldatei-Verlust zur
  Nichtverfügbarkeit der lokalen Daten führen. Eine sichere Aufbewahrung der Sicherung
  (`.mhbk` mit Passwort) ist der einzige Ausweg.
- AES-GCM ohne AAD: AEAD ist allein durch den MAC geschützt; keine zusätzlichen Referenzen.
