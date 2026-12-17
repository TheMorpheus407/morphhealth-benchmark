import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core/store.dart';
import 'package:morphhealth/shared.dart';
import 'package:morphhealth/transfer.dart';

void main() {
  test('export fixtures and Gregorian calendar validation', () {
    validateDocument(emptyDocument());
    validateDocument(exampleDocument());
    expect(isDiaryDate('2024-02-29'), isTrue);
    for (final invalid in [
      '2023-02-29',
      '2026-04-31',
      '2026-8-01',
      '0000-01-01',
    ]) {
      expect(isDiaryDate(invalid), isFalse);
    }
  });

  test('requires complete and consistent fields before replacement', () {
    final mutators = <void Function(Map<String, dynamic>)>[
      (d) => d['version'] = 2,
      (d) => d['settings']['visible'].remove('weight'),
      (d) => d['settings']['goals'] = {'water': -1},
      (d) => d['foods'][0]['baseUnit'] = 'lb',
      (d) => d['meals'][0]['time'] = '25:00',
      (d) => d['weights'].add({...d['weights'][0], 'id': 'w2'}),
      (d) => d['periods'][0]['end'] = null,
      (d) => d['periods'][0]['end'] = '2026-03-01',
      (d) => d['periods'][0]['end'] = d['periods'][1]['date'],
      (d) => d['symptoms'][0]['intensity'] = 11,
      (d) => d['symptoms'][0]['note'] = 12,
    ];
    for (final change in mutators) {
      final doc =
          jsonDecode(jsonEncode(exampleDocument())) as Map<String, dynamic>;
      change(doc);
      expect(() => validateDocument(doc), throwsFormatException);
    }
  });

  testWidgets(
    'requires acknowledgement before exporting plain text; cancel preserves journal',
    (tester) async {
      final model = AppModel(exampleDocument(), (_) async {});
      final calls = <MethodCall>[];
      const channel = MethodChannel('de.themorpheus.morphhealth/vault');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        calls.add(call);
        return null;
      });
      await tester.pumpWidget(
        MaterialApp(
          home: ModelScope(
            model: model,
            child: const Scaffold(
              body: SingleChildScrollView(child: DataTools()),
            ),
          ),
        ),
      );
      await tester.tap(find.text('JSON exportieren'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Unverschlüsselte Datei erstellen?'), findsOneWidget);
      await tester.tap(find.text('Abbrechen'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(calls, isEmpty);
      expect(model.doc, exampleDocument());
    },
  );

  testWidgets(
    'restore cancellation makes no request; deletion requires confirmation',
    (tester) async {
      final data = exampleDocument();
      data['settings']['language'] = 'en';
      final saved = <Map>[];
      final model = AppModel(data, (doc) async => saved.add(doc));
      await tester.pumpWidget(
        MaterialApp(
          home: ModelScope(
            model: model,
            child: const Scaffold(
              body: SingleChildScrollView(child: DataTools()),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Restore backup'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Unlock backup'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(saved, isEmpty);
      await tester.tap(find.text('Erase all data'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(saved, isEmpty);
      await tester.tap(find.text('Erase everything'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(saved.single, emptyDocument());
    },
  );
}
