import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core/storage.dart';
import 'package:morphhealth/tracking/tracking.dart';
import 'package:morphhealth/ui/common.dart';

class _TestStore extends EncryptedStore {
  _TestStore() : super(Directory('.dart_tool'), List.filled(32, 0));

  @override
  Future<void> write(Json document) async {
    parseDocument(document);
  }
}

Future<AppState> _mount(
  WidgetTester tester,
  Widget child, {
  String language = 'en',
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(411, 915);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final state = AppState(
    _TestStore(),
    FoodClient(
      baseUrl: 'https://localhost:8788',
      userAgent: 'MorphHealth test',
    ),
    emptyDocument(),
  )..setDate('2026-09-20');
  await tester.pumpWidget(
    AppScope(
      state: state,
      child: MaterialApp(
        locale: Locale(language),
        supportedLocales: const [Locale('de'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return state;
}

Finder _field(String label) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == label,
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String label, String value) async {
  final field = _field(label);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('optional goals, quick water and caffeine use the selected day', (
    tester,
  ) async {
    final state = await _mount(tester, NutritionPage(onTrends: () {}));
    await _tap(tester, find.byTooltip('Manage daily goals'));
    await _type(tester, 'Water', '1900');
    await _type(tester, 'Energy', '2050');
    await _tap(tester, find.text('Save'));
    expect(state.settings['goals'], {'water': 1900, 'kcal': 2050});

    await _tap(tester, find.text('+ 250 ml'));
    expect(state.dayNutrition('2026-09-20')['waterMl'], 250);
    await _tap(tester, find.byTooltip('Log caffeine'));
    await _type(tester, 'Amount', '85');
    await _tap(tester, find.text('Save'));
    final day = state.dayNutrition('2026-09-20');
    expect(day['loggedCaffeineMg'], 85);
    expect((day['totals'] as Json)['caffeine'], 85);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'custom nutrients support portions, repeated entries and millilitres',
    (tester) async {
      final state = await _mount(tester, NutritionPage(onTrends: () {}));
      await _tap(tester, find.text('Log food'));
      await _tap(tester, find.text('Custom'));
      await _tap(tester, find.text('Create custom food'));
      await _type(tester, 'Name', 'Overnight oats');
      await _type(tester, 'Energy', '300');
      await _tap(tester, find.text('Vitamins'));
      await _type(tester, 'Vitamin B12', '6');
      await _tap(tester, find.text('Minerals'));
      await _type(tester, 'Iron', '2');
      await _tap(tester, find.text('Save'));
      expect(state.rows('foods').single['name'], 'Overnight oats');
      await _tap(tester, find.byTooltip('Add to favorites'));
      expect(state.settings['favoriteFoodIds'], [
        state.rows('foods').single['id'],
      ]);
      await _tap(tester, find.text('Overnight oats'));
      await _tap(tester, find.widgetWithText(DropdownButton<String>, 'g'));
      await _tap(tester, find.text('servings').last);
      await _type(tester, 'Size of one serving', '40');
      await _type(tester, 'Amount', '1.5');
      await _tap(tester, find.text('Save'));
      final day = state.dayNutrition('2026-09-20');
      final totals = day['totals'] as Json;
      expect(totals['kcal'], closeTo(180, 1e-8));
      expect(totals['vitaminB12'], closeTo(3.6, 1e-8));
      expect(totals['iron'], closeTo(1.2, 1e-8));

      await _tap(tester, find.text('Log food'));
      await _tap(tester, find.text('Recent'));
      await _tap(tester, find.text('Overnight oats'));
      expect(
        tester.widget<TextField>(_field('Amount')).controller!.text,
        '1.5',
      );
      await _tap(tester, find.text('Save'));
      expect(state.rows('entries'), hasLength(2));

      await _tap(tester, find.text('Log food'));
      await _tap(tester, find.text('Favorites'));
      await _tap(tester, find.text('Overnight oats'));
      await _tap(tester, find.widgetWithText(DropdownButton<String>, 'g'));
      await _tap(tester, find.text('ml').last);
      await _type(tester, 'Density for the conversion', '1.2');
      await _tap(tester, find.text('Save'));
      expect(state.rows('entries').last['unit'], 'ml');
      final combined = state.dayNutrition('2026-09-20')['totals'] as Json;
      expect(combined['kcal'], closeTo(720, 1e-8));
      expect(combined['vitaminB12'], closeTo(14.4, 1e-8));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('weight converts pounds and symptoms accept intensity zero', (
    tester,
  ) async {
    final state = await _mount(
      tester,
      Builder(
        builder: (context) => Column(
          children: [
            TextButton(
              onPressed: () => openWeightEditor(context),
              child: const Text('Open weight'),
            ),
            TextButton(
              onPressed: () => openSymptomEditor(context),
              child: const Text('Open symptom'),
            ),
          ],
        ),
      ),
      language: 'de',
    );
    await _tap(tester, find.text('Open weight'));
    await _tap(tester, find.text('lb'));
    await _type(tester, 'Gewicht', '150,5');
    await _tap(tester, find.text('Speichern'));
    expect(state.rows('weights').single['kg'], closeTo(68.265651685, 1e-8));

    await _tap(tester, find.text('Open symptom'));
    await _type(tester, 'Symptomname', 'Kopfschmerz');
    await _type(tester, 'Notiz (optional)', 'Morgens');
    await _tap(tester, find.text('Speichern'));
    final symptom = state.rows('symptoms').single;
    expect(symptom['name'], 'Kopfschmerz');
    expect(symptom['note'], 'Morgens');
    expect(symptom['intensity'], 0);
    expect(symptom['date'], state.date);
    expect(tester.takeException(), isNull);
  });
}
