import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/main.dart';
import 'package:morphhealth/platform/platform_bridge.dart';
import 'package:morphhealth/state/app_controller.dart';
import 'package:morphhealth/ui/screens/app_shell.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

/// Plattformattrappe für Tests.
///
/// Hält Datenverzeichnis und Datenschlüssel im Testprozess und ersetzt die
/// Dokumentauswahl durch einfache Listen.
class FakePlatformApi implements PlatformApi {
  FakePlatformApi({required this.dataDir});

  final String dataDir;

  Uint8List _key = Uint8List.fromList(
    List<int>.generate(kDataKeyLength, (i) => (i * 7 + 3) & 0xff),
  );

  /// Lässt das Laden des Schlüssels fehlschlagen.
  bool failKey = false;

  /// Anzahl der Schlüsselwechsel.
  int resetCalls = 0;

  /// Ob beim letzten Schlüsselwechsel das Journal gelöscht wurde.
  bool lastDeleteJournal = false;

  /// Dokument, das die nächste Auswahl liefert.
  PickedDocument? nextDocument;

  /// Gespeicherte Dokumente in Reihenfolge der Aufrufe.
  final List<SavedDocument> saved = <SavedDocument>[];

  /// Inhalte der gespeicherten Dokumente.
  final List<Uint8List> savedBytes = <Uint8List>[];

  /// Aktueller Datenschlüssel.
  Uint8List get key => Uint8List.fromList(_key);

  @override
  Future<String> dataDirectory() async => dataDir;

  @override
  Future<Uint8List> loadOrCreateDataKey() async {
    if (failKey) {
      throw MorphHealthException('key_unavailable', 'Testfehler');
    }
    return Uint8List.fromList(_key);
  }

  @override
  Future<Uint8List> resetDataKey({required bool deleteJournal}) async {
    resetCalls++;
    lastDeleteJournal = deleteJournal;
    if (deleteJournal) {
      final directory = Directory(dataDir);
      if (directory.existsSync()) {
        for (final entity in directory.listSync()) {
          if (entity is File) entity.deleteSync();
        }
      }
    }
    _key = Uint8List.fromList(
      List<int>.generate(kDataKeyLength, (i) => (_key[i] + 1) & 0xff),
    );
    return Uint8List.fromList(_key);
  }

  @override
  Future<StorageInfo> storageInfo() async {
    final file = File('$dataDir/${JournalStore.journalFileName}');
    return StorageInfo(
      dataDir: dataDir,
      journalFile: file.path,
      journalBytes: file.existsSync() ? file.lengthSync() : 0,
      keyWrapPresent: true,
      keystore: 'TestKeystore',
      keystoreAlias: 'morphhealth.dek.v1',
    );
  }

  @override
  Future<PickedDocument?> readDocument({
    List<String> mimeTypes = const <String>['*/*'],
  }) async {
    final document = nextDocument;
    nextDocument = null;
    return document;
  }

  @override
  Future<SavedDocument?> writeDocument({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    final document = SavedDocument(
      name: fileName,
      size: bytes.length,
      uri: 'content://test/$fileName',
    );
    saved.add(document);
    savedBytes.add(Uint8List.fromList(bytes));
    return document;
  }
}

/// Legt ein temporäres Datenverzeichnis an und räumt es am Testende ab.
Directory createTempDataDir() {
  final directory = Directory.systemTemp.createTempSync('morphhealth_test_');
  addTearDown(() {
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });
  return directory;
}

/// Stellt die Anzeige des Referenzgeräts ein (1080 × 2400 @ 420 dpi).
void usePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
}

/// Gibt echter Dateiarbeit Zeit und zeichnet danach neu.
Future<void> settle(WidgetTester tester, {int rounds = 12}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}

/// Wartet, bis der Rahmen der Anwendung sichtbar ist.
Future<void> waitForShell(WidgetTester tester) async {
  for (var i = 0; i < 400; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 20));
    if (find.byType(AppShell).evaluate().isNotEmpty) break;
  }
  await tester.pumpAndSettle();
}

/// Startet die Anwendung und wartet, bis der Rahmen sichtbar ist.
Future<AppController> startApp(
  WidgetTester tester,
  FakePlatformApi platform,
) async {
  await tester.pumpWidget(MorphHealthApp(platform: platform));
  await waitForShell(tester);
  return tester.widget<AppShell>(find.byType(AppShell)).controller;
}

/// Scrollt den nächsten umgebenden Scrollbereich, bis [finder] sichtbar ist.
///
/// Ist das Element bereits im Baum (auch unterhalb des sichtbaren Bereichs),
/// wird es direkt in den sichtbaren Bereich gebracht. Andernfalls wird der
/// vorderste Scrollbereich schrittweise weitergescrollt.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  final elements = finder.evaluate();
  if (elements.isNotEmpty) {
    await tester.runAsync(
      () => Scrollable.ensureVisible(
        elements.first,
        alignment: 0.5,
        duration: Duration.zero,
      ),
    );
    await settle(tester);
    return;
  }
  await tester.scrollUntilVisible(
    finder,
    160,
    scrollable: find.byType(Scrollable).last,
  );
  await settle(tester);
}

/// Scrollt einen ausdrücklich benannten Scrollbereich, bis [finder] im Baum ist.
///
/// In Formularen enthält jedes Textfeld selbst einen Scrollbereich. Deshalb
/// wird hier nicht der letzte gefundene Bereich bewegt, sondern der benannte.
/// Gesucht wird zuerst in Richtung [step], danach in Gegenrichtung; der Zug
/// beginnt im linken Innenabstand der Liste, damit kein Textfeld die Geste
/// abfängt. Wird das Ziel nicht gefunden, bricht die Funktion mit einer
/// eindeutigen Meldung ab.
Future<void> revealIn(
  WidgetTester tester,
  Finder finder, {
  required Finder list,
  Offset step = const Offset(0, -240),
}) async {
  if (finder.evaluate().isNotEmpty) {
    await scrollTo(tester, finder);
    return;
  }
  for (final direction in <Offset>[step, -step]) {
    for (var i = 0; i < 60 && finder.evaluate().isEmpty; i++) {
      final origin = tester.getTopLeft(list) + const Offset(8, 300);
      await tester.dragFrom(origin, direction);
      await tester.pump(const Duration(milliseconds: 20));
    }
    if (finder.evaluate().isNotEmpty) break;
  }
  if (finder.evaluate().isEmpty) {
    throw StateError(
      'revealIn: Das Ziel wurde im benannten Scrollbereich nicht gefunden.',
    );
  }
  await scrollTo(tester, finder);
}

/// Führt eine Aktion mit echter Dateiarbeit aus und zeichnet danach neu.
Future<void> runAsync(WidgetTester tester, Future<void> Function() action) async {
  await tester.runAsync(action);
  await settle(tester);
}

/// Wartet auf echte Arbeit (z. B. eine Schlüsselableitung im Isolat), bis
/// [condition] erfüllt ist, und zeichnet danach neu.
Future<void> waitUntil(
  WidgetTester tester,
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!condition() && DateTime.now().isBefore(deadline)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}

/// Wechselt zu einem Bereich der Navigationsleiste.
Future<void> openTab(WidgetTester tester, String label) async {
  final destination = find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );
  await tester.tap(destination);
  await settle(tester);
}

/// Eingabefeld mit einer bestimmten Beschriftung.
Finder fieldWithLabel(String label) => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.labelText == label,
      skipOffstage: false,
    );

/// Textfeld mit einem bestimmten Hinweis.
Finder fieldWithHint(String hint) => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.hintText == hint,
      skipOffstage: false,
    );

/// Auswahlfeld mit einer bestimmten Beschriftung.
Finder dropdownWithLabel(String label) => find.byWidgetPredicate(
      (widget) =>
          widget is DropdownButtonFormField &&
          widget.decoration.labelText == label,
      skipOffstage: false,
    );
