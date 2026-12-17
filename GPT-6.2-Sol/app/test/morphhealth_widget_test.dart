import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core/domain.dart';
import 'package:morphhealth/core/storage.dart';
import 'package:morphhealth/main.dart';
import 'package:morphhealth/ui/cycle.dart';

void main() {
  testWidgets(
    'starts in German and persists the language selected in settings',
    (tester) async {
      final store = await _startApp(tester);
      expect(
        find.widgetWithText(NavigationDestination, 'Übersicht'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Einstellungen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deutsch'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English').last);
      await _waitFor(tester, find.text('Language'));

      final saved = (await tester.runAsync(store.read))!;
      expect((saved['settings'] as Json)['language'], 'en');

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(NavigationDestination, 'Overview'),
        findsOneWidget,
      );
    },
  );

  testWidgets('saves spotting without a note and shows it in the shared day', (
    tester,
  ) async {
    final store = await _startApp(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Zyklus'));
    await tester.pumpAndSettle();

    final cycle = find.byType(CyclePage);
    final record = find.widgetWithText(FilledButton, 'Periode');
    await tester.scrollUntilVisible(
      record,
      250,
      scrollable: find.descendant(of: cycle, matching: find.byType(Scrollable)),
    );
    await tester.tap(record);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blutungstag hinzufügen'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Schmierblutung (Spotting)').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Übernehmen'));
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Speichern');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await _waitFor(tester, find.byTooltip('Tagesdetail öffnen'));

    final saved = (await tester.runAsync(store.read))!;
    final period = rowsOf(saved, 'periods').single;
    expect(period['note'], isNull);
    expect(period['flows'], {period['start']: 'spotting'});

    final detail = find.byTooltip('Tagesdetail öffnen');
    await tester.ensureVisible(detail);
    await tester.tap(detail);
    await tester.pumpAndSettle();
    expect(find.text('Tagesdetail'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(PeriodTile),
        matching: find.text('Schmierblutung (Spotting)'),
      ),
      findsOneWidget,
    );
  });
}

Future<EncryptedStore> _startApp(WidgetTester tester) async {
  final scratch = Directory('.dart_tool').absolute..createSync(recursive: true);
  final directory = scratch.createTempSync('widget-test-');
  addTearDown(() => directory.deleteSync(recursive: true));
  final key = Uint8List.fromList(List<int>.generate(32, (index) => index));
  final store = EncryptedStore(directory, key);

  final messenger = tester.binding.defaultBinaryMessenger;
  const channel = MethodChannel('morphhealth/local');
  messenger.setMockMethodCallHandler(channel, (call) async {
    expect(call.method, 'openStore');
    return {'path': directory.path, 'key': key};
  });
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  await tester.binding.setSurfaceSize(const Size(412, 914));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(const MorphHealth());
  await _waitFor(tester, find.byType(NavigationBar));
  return store;
}

Future<void> _waitFor(WidgetTester tester, Finder target) async {
  // File IO and storage isolates progress in real time.
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (target.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(target, findsOneWidget);
  await tester.pumpAndSettle();
}
