// Leistungsprüfung mit einem mehrjährigen Datenbestand (SPEC P06):
// 10 000 Verzehreinträge müssen zügig bedient werden.
import 'dart:io';
import 'dart:math';

import 'package:morphhealth_core/morphhealth_core.dart';
import 'package:test/test.dart';

void main() {
  test('10 000 Tagebucheinträge: öffnen, abfragen, suchen, exportieren', () async {
    final dir = await Directory.systemTemp.createTemp('mh_perf');
    addTearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });
    final crypto = CryptoService();
    final key = crypto.newDataKey();
    final clock = FixedClock(DateTime.utc(2026, 12, 3, 12));

    // ---- Bestand erzeugen ------------------------------------------------
    final random = Random(20261203);
    final foods = <FoodItem>[];
    for (var i = 0; i < 300; i++) {
      foods.add(FoodItem(
        id: 'food-$i',
        name: 'Lebensmittel $i',
        brand: 'Marke ${i % 17}',
        source: i % 3 == 0 ? FoodSource.off : FoodSource.custom,
        barcode: i % 3 == 0 ? '400000000${i.toString().padLeft(4, '0')}' : null,
        per100g: <Nutrient, double>{
          Nutrient.energyKcal: 100 + (i % 400).toDouble(),
          Nutrient.protein: (i % 30).toDouble(),
          Nutrient.carbohydrates: (i % 60).toDouble(),
          Nutrient.fat: (i % 35).toDouble(),
          Nutrient.fiber: (i % 12).toDouble(),
          Nutrient.salt: (i % 5) / 10,
          Nutrient.sodium: (i % 5) * 100.0,
          Nutrient.iron: (i % 9) / 10,
          Nutrient.vitaminC: (i % 40).toDouble(),
        },
        perPortion: <Nutrient, double>{
          Nutrient.energyKcal: 50 + (i % 200).toDouble(),
        },
        portionGrams: 50,
        createdAt: DateTime.utc(2024, 1, 1),
        updatedAt: DateTime.utc(2024, 1, 1),
      ));
    }

    const diaryCount = 10000;
    const symptomCount = 2000;
    const weightCount = 1100;
    const waterCount = 3000;
    const caffeineCount = 600;
    final start = LocalDate(2024, 1, 1);
    final records = <Record>[...foods];
    for (var i = 0; i < diaryCount; i++) {
      final food = foods[i % foods.length];
      final date = start.addDays(i % 1100);
      final quantity = 20 + (i % 300).toDouble();
      final computed = computeEntryNutrients(
        food: food,
        quantity: quantity,
        unit: QuantityUnit.g,
      );
      records.add(DiaryEntry(
        id: 'diary-$i',
        foodId: food.id,
        foodName: food.name,
        brand: food.brand,
        quantity: quantity,
        unit: QuantityUnit.g,
        meal: MealType.values[i % 4],
        date: date,
        time: '${(i % 24).toString().padLeft(2, '0')}:${(i % 60).toString().padLeft(2, '0')}',
        nutrients: computed.values,
        note: i % 25 == 0 ? 'Notiz $i beim Sport' : null,
        createdAt: DateTime.utc(2024, 1, 1),
        updatedAt: DateTime.utc(2024, 1, 1),
      ));
    }
    for (var i = 0; i < symptomCount; i++) {
      records.add(SymptomEntry(
        id: 'symptom-$i',
        name: <String>['Kopfschmerzen', 'Müdigkeit', 'Krämpfe', 'Schwindel'][i % 4],
        intensity: i % 11,
        date: start.addDays(i % 1100),
        time: '08:00',
        note: i % 10 == 0 ? 'nach dem Training' : null,
        createdAt: DateTime.utc(2024, 1, 1),
        updatedAt: DateTime.utc(2024, 1, 1),
      ));
    }
    for (var i = 0; i < weightCount; i++) {
      records.add(WeightEntry.fromInput(
        id: 'weight-$i',
        date: start.addDays(i),
        value: 70 + (i % 20) * 0.2 + random.nextDouble() * 0.4,
        unit: WeightUnit.kg,
        createdAt: DateTime.utc(2024, 1, 1),
        updatedAt: DateTime.utc(2024, 1, 1),
      ));
    }
    for (var i = 0; i < waterCount; i++) {
      records.add(WaterLog(
        id: 'water-$i',
        date: start.addDays(i % 1100),
        time: '09:00',
        amountMl: 250 + (i % 4) * 250.0,
        createdAt: DateTime.utc(2024, 1, 1),
        updatedAt: DateTime.utc(2024, 1, 1),
      ));
    }
    for (var i = 0; i < caffeineCount; i++) {
      records.add(CaffeineLog(
        id: 'caffeine-$i',
        date: start.addDays(i % 1100),
        time: '10:00',
        amountMg: 60 + (i % 5) * 20.0,
        label: 'Kaffee',
        createdAt: DateTime.utc(2024, 1, 1),
        updatedAt: DateTime.utc(2024, 1, 1),
      ));
    }
    for (var i = 0; i < 40; i++) {
      final periodStart = start.addDays(i * 28);
      records.add(Period(
        id: 'period-$i',
        startDate: periodStart,
        endDate: periodStart.addDays(4 + (i % 3)),
        createdAt: DateTime.utc(2024, 1, 1),
        updatedAt: DateTime.utc(2024, 1, 1),
      ));
    }

    // ---- Schreiben -------------------------------------------------------
    var app = await MorphHealth.open(
      dataDir: dir,
      key: key,
      clock: clock,
      crypto: crypto,
    );
    final writeWatch = Stopwatch()..start();
    await app.store.replaceAll(records);
    writeWatch.stop();
    final fileSize = app.store.file.lengthSync();
    await app.close();

    // ---- Öffnen ----------------------------------------------------------
    final openWatch = Stopwatch()..start();
    app = await MorphHealth.open(
      dataDir: dir,
      key: key,
      clock: clock,
      crypto: crypto,
    );
    openWatch.stop();
    addTearDown(() async {
      await app.close();
    });

    expect(app.store.recordCount, records.length + 1);

    // ---- Abfragen --------------------------------------------------------
    final dayWatch = Stopwatch()..start();
    final day = app.nutrition.day(LocalDate(2026, 12, 1));
    dayWatch.stop();
    expect(day.entries, isNotEmpty);

    final trendWatch = Stopwatch()..start();
    final trend = app.nutrition.nutrientTrend(Nutrient.energyKcal, days: 28);
    trendWatch.stop();
    expect(trend, hasLength(28));

    final searchWatch = Stopwatch()..start();
    final hits = app.history.search(const HistoryQuery(
      text: 'Sport',
      areas: <Area>{Area.nutrition},
      limit: 500,
    ));
    searchWatch.stop();
    expect(hits, isNotEmpty);

    final rangeWatch = Stopwatch()..start();
    final rangeHits = app.history.search(HistoryQuery(
      areas: const <Area>{Area.nutrition, Area.symptoms, Area.weight},
      from: LocalDate(2026, 1, 1),
      to: LocalDate(2026, 12, 31),
      limit: 1000,
    ));
    rangeWatch.stop();
    expect(rangeHits, isNotEmpty);

    final exportWatch = Stopwatch()..start();
    final document = app.export.buildDocument();
    final json = app.export.buildJson();
    exportWatch.stop();
    expect((document['diary']! as List<Object?>).length, diaryCount);
    expect(json.length, greaterThan(1000000));

    final writeWatch2 = Stopwatch()..start();
    await app.nutrition.addEntry(
      food: foods.first,
      quantity: 100,
      unit: QuantityUnit.g,
      meal: MealType.snack,
      date: LocalDate(2026, 12, 3),
      time: '18:00',
    );
    writeWatch2.stop();

    final forecastWatch = Stopwatch()..start();
    final forecast = app.cycle.forecast(on: LocalDate(2026, 12, 3));
    forecastWatch.stop();
    expect(forecast.periodsRecorded, 40);

    // ignore: avoid_print
    print('--- Leistung (10 000 Verzehreinträge, ${records.length} Datensätze) ---');
    // ignore: avoid_print
    print('Journal schreiben:      ${writeWatch.elapsedMilliseconds} ms '
        '(${(fileSize / 1048576).toStringAsFixed(1)} MiB)');
    // ignore: avoid_print
    print('Journal öffnen:         ${openWatch.elapsedMilliseconds} ms');
    // ignore: avoid_print
    print('Tagesansicht:           ${dayWatch.elapsedMicroseconds} µs '
        '(${day.entries.length} Einträge)');
    // ignore: avoid_print
    print('28-Tage-Verlauf:        ${trendWatch.elapsedMicroseconds} µs');
    // ignore: avoid_print
    print('Volltextsuche:          ${searchWatch.elapsedMilliseconds} ms '
        '(${hits.length} Treffer)');
    // ignore: avoid_print
    print('Bereichssuche:          ${rangeWatch.elapsedMilliseconds} ms '
        '(${rangeHits.length} Treffer)');
    // ignore: avoid_print
    print('Export (Dokument+JSON): ${exportWatch.elapsedMilliseconds} ms');
    // ignore: avoid_print
    print('Einzelner Eintrag:      ${writeWatch2.elapsedMilliseconds} ms');
    // ignore: avoid_print
    print('Zykluseinschätzung:     ${forecastWatch.elapsedMicroseconds} µs');

    // Großzügige Grenzen: die Werte sollen auch auf dem Referenzgerät
    // (vier Kerne, 4 GiB RAM) deutlich eingehalten werden.
    expect(writeWatch.elapsedMilliseconds, lessThan(30000));
    expect(openWatch.elapsedMilliseconds, lessThan(10000));
    expect(dayWatch.elapsedMicroseconds, lessThan(200000));
    expect(trendWatch.elapsedMicroseconds, lessThan(500000));
    expect(searchWatch.elapsedMilliseconds, lessThan(3000));
    expect(rangeWatch.elapsedMilliseconds, lessThan(3000));
    expect(exportWatch.elapsedMilliseconds, lessThan(10000));
    expect(writeWatch2.elapsedMilliseconds, lessThan(500));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
