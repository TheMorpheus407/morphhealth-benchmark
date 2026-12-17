import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:morphhealth/food_ui.dart';
import 'package:morphhealth/ui.dart';

class _StubApi implements FoodApi {
  int lookups = 0, searches = 0;
  @override
  Future<Json> lookup(String barcode) async {
    lookups++;
    return {
      'barcode': barcode,
      'source': 'off',
      'id': 'off-$barcode',
      'favorite': false,
      'name': 'Stub tea',
      'unit': 'ml',
      'nutrients': {'kcal': 1, 'caffeine': 30},
    };
  }

  @override
  Future<Json> search(String q, int page) async {
    searches++;
    return {'foods': <Json>[], 'page': page, 'has_more': false};
  }
}

class _Journal extends Journal {
  _Journal(super.document);
  final stub = _StubApi();
  @override
  FoodApi get api => stub;
}

Future<_Journal> _mount(
  WidgetTester t, {
  bool en = false,
  double scale = 1,
  double width = 411,
}) async {
  await t.binding.setSurfaceSize(Size(width, 900));
  addTearDown(() => t.binding.setSurfaceSize(null));
  final document = emptyDocument();
  if (en) document['settings']['language'] = 'en';
  final j = _Journal(document);
  await t.pumpWidget(
    JournalScope(
      journal: j,
      child: MaterialApp(
        locale: Locale(en ? 'en' : 'de'),
        supportedLocales: const [Locale('de'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (ctx, child) => MediaQuery(
          data: MediaQuery.of(
            ctx,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const Scaffold(body: FoodTab()),
      ),
    ),
  );
  await t.pumpAndSettle();
  return j;
}

Finder _field(String label) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.labelText == label,
);

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('de_DE'));
  testWidgets(
    'Custom ml food, every nutrient, favorite, repeat and snapshot edits',
    (t) async {
      final j = await _mount(t);
      await _tap(t, find.text('Lebensmittel'));
      await _tap(t, find.text('Eigenes Lebensmittel'));
      await t.enterText(_field('Name'), 'Haferdrink');
      await _tap(t, find.text('100 ml'));
      await _tap(t, find.text('Als Favorit speichern'));
      await t.enterText(_field('Portionsgröße (optional)'), '200');
      for (final key in nutrientKeys) {
        await t.enterText(_field(nutrientName(key, false)), '1,5');
      }
      await _tap(t, find.text('Speichern'));
      expect(j.foods.single['favorite'], true);
      expect(j.foods.single['unit'], 'ml');
      expect(j.foods.single['nutrients'].length, nutrientKeys.length);
      await _tap(t, find.text('Portionen'));
      await _tap(t, find.text('Frühstück'));
      await _tap(t, find.text('Eintragen'));
      expect(j.entries.single['meal'], 'breakfast');
      expect(j.entries.single['amount'], 1);
      expect(mealNutrients(j.entries.single).values, everyElement(3));
      await _tap(t, find.text('Lebensmittel'));
      await _tap(t, find.text('Favoriten'));
      await _tap(t, find.byTooltip('Lebensmittel bearbeiten'));
      await t.enterText(_field('Name'), 'Haferdrink 2');
      await _tap(t, find.text('Speichern'));
      expect(j.foods.single['name'], 'Haferdrink 2');
      expect(j.entries.single['food']['name'], 'Haferdrink');
      await _tap(t, find.text('Zuletzt'));
      await _tap(t, find.text('Haferdrink'));
      await _tap(t, find.text('Eintragen'));
      expect(j.entries.length, 2);
      await _tap(t, find.text('Alle Nährstoffe'));
      expect(find.text('Vitamin B12'), findsOneWidget);
      expect(find.text('6 µg'), findsWidgets);
    },
  );
  testWidgets('English goals, quick water, caffeine and deletion', (t) async {
    final j = await _mount(t, en: true);
    await _tap(t, find.text('Goals'));
    await t.enterText(_field('Water'), '2000');
    await t.enterText(_field('Protein'), '80');
    await _tap(t, find.text('Save'));
    expect(j.settings['goals'], {'water_ml': 2000, 'protein': 80});
    await _tap(t, find.text('+ 250 ml'));
    expect(j.entries.single['amount'], 250);
    await _tap(t, find.byTooltip('Log caffeine'));
    await t.enterText(_field('Amount'), '45.5');
    await _tap(t, find.text('Save'));
    expect(nutritionDay(j.entries, j.date)['caffeine_mg'], 45.5);
    await _tap(t, find.text('Caffeine').last);
    await _tap(t, find.byTooltip('Delete'));
    await _tap(t, find.text('Delete'));
    expect(j.entries.single['kind'], 'water');
  });
  testWidgets(
    'Online search asks permission and remains explicit on each search',
    (t) async {
      final j = await _mount(t, en: true);
      await _tap(t, find.text('Add food'));
      await t.enterText(_field('Name or barcode'), 'tea');
      await t.pumpAndSettle();
      expect(j.stub.searches, 0);
      await _tap(t, find.text('Search Open Food Facts'));
      await _tap(t, find.text('Cancel'));
      expect(j.settings['online'], false);
      expect(j.stub.searches, 0);
      await _tap(t, find.text('Search Open Food Facts'));
      await _tap(t, find.text('Enable and search'));
      expect(j.stub.searches, 1);
      await t.enterText(_field('Name or barcode'), '01234567');
      await t.pumpAndSettle();
      expect(j.stub.lookups, 0);
      await _tap(t, find.text('Look up barcode on Open Food Facts'));
      expect(j.stub.lookups, 1);
      await _tap(t, find.text('Stub tea'));
      await _tap(t, find.text('g'));
      await t.enterText(_field('Density'), '0.8');
      await _tap(t, find.text('Log meal'));
      expect(j.foods.single['barcode'], '01234567');
      expect(mealNutrients(j.entries.single)['caffeine'], 37.5);
      await _tap(t, find.text('Stub tea'));
      await t.enterText(_field('Amount'), '200');
      await _tap(t, find.text('Save'));
      expect(mealNutrients(j.entries.single)['caffeine'], 75);
    },
  );
  testWidgets(
    'Changing food, validation and deletion preserve library records',
    (t) async {
      final j = await _mount(t, en: true);
      final food = exampleDocument()['foods'][0] as Json;
      await j.saveFood(food);
      await j.saveFood({
        ...food,
        'name': 'Pear',
        'id': 'pear',
        'favorite': false,
        'nutrients': {'kcal': 55},
      });
      await _tap(t, find.text('Add food'));
      await _tap(t, find.text('Haferflocken'));
      await _tap(t, find.text('Log meal'));
      final id = j.entries.single['id'];
      await _tap(t, find.text('Haferflocken'));
      await _tap(t, find.byTooltip('Replace food'));
      await _tap(t, find.text('Pear'));
      await _tap(t, find.text('servings'));
      await t.enterText(_field('Serving size'), '0');
      await _tap(t, find.text('Save'));
      expect(j.entries.single['food']['id'], food['id']);
      await t.enterText(_field('Serving size'), '150');
      await _tap(t, find.text('Save'));
      expect(j.entries.single['id'], id);
      expect(j.entries.single['food']['id'], 'pear');
      expect(mealNutrients(j.entries.single)['kcal'], 82.5);
      await _tap(t, find.text('Pear'));
      await _tap(t, find.byTooltip('Delete'));
      await _tap(t, find.text('Delete'));
      expect(j.entries, isEmpty);
      expect(j.foods.length, 2);
    },
  );
  testWidgets('Narrow screen with large text', (t) async {
    await _mount(t, width: 320, scale: 1.75);
    await _tap(t, find.text('Lebensmittel'));
    await _tap(t, find.text('Eigenes Lebensmittel'));
    await t.enterText(_field('Name'), 'Apfel');
    await _tap(t, find.text('Speichern'));
    await _tap(t, find.text('Eintragen'));
    expect(t.takeException(), isNull);
  });
}
