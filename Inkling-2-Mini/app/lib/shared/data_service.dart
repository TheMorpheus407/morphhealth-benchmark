import 'dart:convert';

import 'models.dart';
import 'storage.dart';

/// Fachliche Anwendung vor gemeinsamen Datenoperationen (Export, Import,
/// Sicherung). Wird von der App und vom mh-CLI verwendet.
class DataService {
  final EncryptedFileStore store;

  DataService(this.store);

  /// Liest den Datenbestand; wirft FormatException bei kaputtem Inhalt.
  Future<HealthData> load(List<int> key) async {
    final json = await store.read(key);
    if (json == null) return HealthData();
    return DataDocument.fromJson(json).data;
  }

  /// Schreibt den Datenbestand verschlüsselt.
  Future<void> save(List<int> key, HealthData data, {String? exportedAt}) async {
    final doc = DataDocument(
      exportedAt: exportedAt ?? DateTime.now().toUtc().toIso8601String(),
      data: data,
    );
    await store.write(key, doc.toJson());
  }

  /// Export des vollständigen Bestands als portables Dokument (JSON).
  String exportPlaintext(HealthData data, {String? exportedAt}) {
    final doc = DataDocument(
      exportedAt: exportedAt ?? DateTime.now().toUtc().toIso8601String(),
      data: data,
    );
    return const JsonEncoder.withIndent('  ').convert(doc.toJson());
  }

  /// Baut das portables Dokument (JSON-Objekt) mit Zeitstempel.
  Map<String, dynamic> exportDocument(HealthData data, {String? exportedAt}) {
    final doc = DataDocument(
      exportedAt: exportedAt ?? DateTime.now().toUtc().toIso8601String(),
      data: data,
    );
    return doc.toJson();
  }

  /// Validiert ein portables Importdokument. Wirft FormatException.
  HealthData import(String documentText) {
    Map<String, dynamic> json;
    try {
      json = jsonDecode(documentText) as Map<String, dynamic>;
    } catch (e) {
      throw FormatException('Ungültiges JSON: $e');
    }
    final doc = DataDocument.fromJson(json);
    return doc.data;
  }

  /// Verschlüsselte Sicherung (Passwortgeschützter JSON-Export).
  Future<List<int>> createBackup({required String passphrase, required HealthData data}) async {
    final doc = DataDocument(
      exportedAt: DateTime.now().toUtc().toIso8601String(),
      data: data,
    );
    final plaintext = utf8.encode(jsonEncode(doc.toJson()));
    return BackupCrypto.create(passphrase: passphrase, plaintext: plaintext);
  }

  /// Wiederherstellung einer Sicherung. Wirft FormatException bei falschem
  /// Passwort oder kaputtem Inhalt.
  Future<HealthData> restoreBackup({required String passphrase, required List<int> backupBytes}) async {
    final plaintext = await BackupCrypto.restore(passphrase: passphrase, bytes: backupBytes);
    final text = utf8.decode(plaintext);
    return import(text);
  }

  /// Löscht den lokalen Datenbestand.
  Future<void> delete(List<int> key) async {
    await store.delete();
  }
}
