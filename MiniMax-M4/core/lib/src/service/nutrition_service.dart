/// Ernährungstagebuch: Lebensmittel, Verzehreinträge, Wasser und Koffein.
library;

import '../model/diary.dart';
import '../model/food.dart';
import '../model/hydration.dart';
import '../model/nutrients.dart';
import '../model/record.dart';
import '../nutrition/calc.dart';
import '../nutrition/off_normalizer.dart';
import '../storage/journal_store.dart';
import '../util/clock.dart';
import '../util/dates.dart';
import '../util/errors.dart';
import '../util/ids.dart';
import '../util/json.dart';
import 'settings_service.dart';

class NutritionService {
  NutritionService({
    required JournalStore store,
    required Clock clock,
    required SettingsService settings,
  })  : _store = store,
        _clock = clock,
        _settings = settings;

  /// Obergrenze für Mengenangaben (g, ml oder Portionen).
  static const double maxQuantity = 20000;

  final JournalStore _store;
  final Clock _clock;
  final SettingsService _settings;

  // -------------------------------------------------------- Lebensmittel

  /// Alle gespeicherten Lebensmittel, nach Name sortiert.
  List<FoodItem> allFoods() {
    final foods = _store.ofKind<FoodItem>(RecordKind.food);
    foods.sort((a, b) {
      final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      return byName != 0 ? byName : a.id.compareTo(b.id);
    });
    return foods;
  }

  List<FoodItem> customFoods() =>
      allFoods().where((food) => food.source == FoodSource.custom).toList();

  List<FoodItem> favorites() =>
      allFoods().where((food) => food.isFavorite).toList();

  FoodItem? foodById(String id) => _store.byId<FoodItem>(id);

  FoodItem? foodByBarcode(String barcode) {
    for (final food in _store.ofKind<FoodItem>(RecordKind.food)) {
      if (food.barcode == barcode) return food;
    }
    return null;
  }

  /// Sucht in den lokalen Lebensmitteln (Name, Marke, Barcode).
  List<FoodItem> searchLocalFoods(String query, {int limit = 50}) {
    final terms = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .toList();
    if (terms.isEmpty) return const <FoodItem>[];
    final result = <FoodItem>[];
    for (final food in allFoods()) {
      final haystack = <String>[
        food.name.toLowerCase(),
        food.brand?.toLowerCase() ?? '',
        food.barcode ?? '',
        ...food.names.values.map((value) => value.toLowerCase()),
      ].join(' ');
      if (terms.every(haystack.contains)) {
        result.add(food);
        if (result.length >= limit) break;
      }
    }
    return result;
  }

  /// Legt ein eigenes Lebensmittel an oder aktualisiert es.
  Future<FoodItem> saveCustomFood({
    String? id,
    required String name,
    String? brand,
    String? barcode,
    NutrientMap? per100g,
    NutrientMap? per100ml,
    NutrientMap? perPortion,
    double? portionGrams,
    double? portionMilliliters,
    String? portionLabel,
    bool? isFavorite,
    String? note,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Der Name des Lebensmittels darf nicht leer sein.',
      );
    }
    if (trimmedName.length > 300) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Der Name ist zu lang (maximal 300 Zeichen).',
      );
    }
    _validateBasis(per100g, per100ml, perPortion);
    _validatePortion(portionGrams, portionMilliliters);

    final now = _clock.nowUtc();
    final existing = id == null ? null : _store.byId<FoodItem>(id);
    if (existing != null && existing.source != FoodSource.custom) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Produkte aus Open Food Facts können nicht bearbeitet werden. '
            'Kopieren Sie das Produkt als eigenes Lebensmittel.',
      );
    }
    final food = FoodItem(
      id: existing?.id ?? newId(),
      name: trimmedName,
      names: <String, String>{_settings.settings.locale: trimmedName},
      brand: _trimOrNull(brand),
      barcode: _trimOrNull(barcode),
      source: FoodSource.custom,
      per100g: _nullIfEmpty(per100g),
      per100ml: _nullIfEmpty(per100ml),
      perPortion: _nullIfEmpty(perPortion),
      portionGrams: portionGrams,
      portionMilliliters: portionMilliliters,
      portionLabel: _trimOrNull(portionLabel),
      isFavorite: isFavorite ?? existing?.isFavorite ?? false,
      note: _trimOrNull(note),
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await _store.put(food);
    return food;
  }

  /// Übernimmt ein Produkt aus Open Food Facts in den lokalen Bestand.
  ///
  /// Ein bereits vorhandenes Produkt mit gleichem Barcode wird aktualisiert.
  Future<FoodItem> adoptOffProduct(OffProductDraft draft, {bool favorite = false}) async {
    final now = _clock.nowUtc();
    final existing = draft.barcode == null ? null : foodByBarcode(draft.barcode!);
    final food = FoodItem(
      id: existing?.id ?? newId(),
      name: draft.name,
      names: draft.names,
      brand: draft.brand,
      barcode: draft.barcode,
      source: FoodSource.off,
      per100g: draft.per100g,
      per100ml: draft.per100ml,
      perPortion: draft.perPortion,
      portionGrams: draft.portionGrams,
      portionMilliliters: draft.portionMilliliters,
      portionLabel: draft.portionLabel,
      isFavorite: favorite || (existing?.isFavorite ?? false),
      valueNotes: draft.valueNotes,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await _store.put(food);
    return food;
  }

  /// Kopiert ein Produkt als eigenes, bearbeitbares Lebensmittel.
  Future<FoodItem> copyAsCustomFood(FoodItem source) async {
    final now = _clock.nowUtc();
    final copy = FoodItem(
      id: newId(),
      name: source.name,
      names: source.names,
      brand: source.brand,
      barcode: source.barcode,
      source: FoodSource.custom,
      per100g: source.per100g,
      per100ml: source.per100ml,
      perPortion: source.perPortion,
      portionGrams: source.portionGrams,
      portionMilliliters: source.portionMilliliters,
      portionLabel: source.portionLabel,
      isFavorite: source.isFavorite,
      valueNotes: source.valueNotes,
      note: source.note,
      createdAt: now,
      updatedAt: now,
    );
    await _store.put(copy);
    return copy;
  }

  Future<FoodItem> setFavorite(String foodId, bool favorite) async {
    final food = _store.byId<FoodItem>(foodId);
    if (food == null) {
      throw MorphHealthException(
        ErrorCodes.notFound,
        'Lebensmittel $foodId wurde nicht gefunden.',
      );
    }
    final next = food.copyWith(isFavorite: favorite, updatedAt: _clock.nowUtc());
    await _store.put(next);
    return next;
  }

  /// Löscht ein Lebensmittel. Bereits erfasste Einträge behalten ihre
  /// Nährwerte, weil diese als Momentaufnahme im Eintrag stehen.
  Future<void> deleteFood(String foodId) async {
    await _store.delete(foodId);
  }

  // ----------------------------------------------------- Verzehreinträge

  List<DiaryEntry> entriesOn(LocalDate date) =>
      _store.onDate<DiaryEntry>(RecordKind.diary, date);

  DiaryEntry? entryById(String id) => _store.byId<DiaryEntry>(id);

  /// Erfasst einen Verzehreintrag.
  Future<DiaryEntry> addEntry({
    required FoodItem food,
    required double quantity,
    required QuantityUnit unit,
    required MealType meal,
    required LocalDate date,
    String? time,
    String? note,
  }) async {
    _validateQuantity(quantity);
    final computed = computeEntryNutrients(food: food, quantity: quantity, unit: unit);
    final now = _clock.nowUtc();
    final entry = DiaryEntry(
      id: newId(),
      foodId: food.id,
      foodName: food.nameFor(_settings.settings.locale),
      brand: food.brand,
      quantity: roundTo(quantity, 4),
      unit: unit,
      meal: meal,
      date: date,
      time: _validateTime(time),
      nutrients: computed.values,
      approximate: computed.approximate,
      note: _trimOrNull(note),
      createdAt: now,
      updatedAt: now,
    );
    await _store.put(entry);
    return entry;
  }

  /// Ändert einen bestehenden Eintrag. Wird [food] angegeben oder die Menge
  /// geändert, werden die Nährwerte neu berechnet.
  Future<DiaryEntry> updateEntry({
    required String id,
    FoodItem? food,
    double? quantity,
    QuantityUnit? unit,
    MealType? meal,
    LocalDate? date,
    String? time,
    bool clearTime = false,
    String? note,
    bool clearNote = false,
  }) async {
    final existing = _store.byId<DiaryEntry>(id);
    if (existing == null) {
      throw MorphHealthException(
        ErrorCodes.notFound,
        'Verzehreintrag $id wurde nicht gefunden.',
      );
    }
    final nextFood = food ?? _store.byId<FoodItem>(existing.foodId);
    final nextQuantity = quantity ?? existing.quantity;
    final nextUnit = unit ?? existing.unit;
    _validateQuantity(nextQuantity);

    NutrientMap? nutrients;
    bool? approximate;
    String? foodName;
    if (food != null || quantity != null || unit != null) {
      if (nextFood != null) {
        final computed = computeEntryNutrients(
          food: nextFood,
          quantity: nextQuantity,
          unit: nextUnit,
        );
        nutrients = computed.values;
        approximate = computed.approximate;
        if (food != null) {
          foodName = nextFood.nameFor(_settings.settings.locale);
        }
      }
    }

    final result = DiaryEntry(
      id: existing.id,
      foodId: food?.id ?? existing.foodId,
      foodName: foodName ?? existing.foodName,
      brand: food != null ? food.brand : existing.brand,
      quantity: roundTo(nextQuantity, 4),
      unit: nextUnit,
      meal: meal ?? existing.meal,
      date: date ?? existing.date,
      time: clearTime ? null : (_validateTime(time) ?? existing.time),
      nutrients: nutrients ?? existing.nutrients,
      approximate: approximate ?? existing.approximate,
      note: clearNote ? null : (_trimOrNull(note) ?? existing.note),
      createdAt: existing.createdAt,
      updatedAt: _clock.nowUtc(),
    );
    await _store.put(result);
    return result;
  }

  /// Erfasst einen bereits protokollierten Eintrag erneut.
  ///
  /// Existiert das Lebensmittel noch, werden die Nährwerte aus dem aktuellen
  /// Stand berechnet; andernfalls wird die Momentaufnahme des Eintrags
  /// übernommen.
  Future<DiaryEntry> repeatEntry(
    String entryId, {
    required LocalDate date,
    String? time,
    MealType? meal,
    double? quantity,
    QuantityUnit? unit,
  }) async {
    final source = _store.byId<DiaryEntry>(entryId);
    if (source == null) {
      throw MorphHealthException(
        ErrorCodes.notFound,
        'Verzehreintrag $entryId wurde nicht gefunden.',
      );
    }
    final nextQuantity = quantity ?? source.quantity;
    final nextUnit = unit ?? source.unit;
    _validateQuantity(nextQuantity);
    final food = _store.byId<FoodItem>(source.foodId);
    final now = _clock.nowUtc();
    if (food != null) {
      return addEntry(
        food: food,
        quantity: nextQuantity,
        unit: nextUnit,
        meal: meal ?? source.meal,
        date: date,
        time: time ?? source.time,
        note: source.note,
      );
    }
    final copy = source.copyFor(
      id: newId(),
      date: date,
      time: time ?? source.time,
      meal: meal ?? source.meal,
      quantity: roundTo(nextQuantity, 4),
      unit: nextUnit,
      createdAt: now,
      updatedAt: now,
    );
    await _store.put(copy);
    return copy;
  }

  Future<void> deleteEntry(String id) async {
    await _store.delete(id);
  }

  // ------------------------------------------------------ Wasser/Koffein

  List<WaterLog> waterOn(LocalDate date) =>
      _store.onDate<WaterLog>(RecordKind.water, date);

  List<CaffeineLog> caffeineOn(LocalDate date) =>
      _store.onDate<CaffeineLog>(RecordKind.caffeine, date);

  /// Übliche Wassermengen für die Schnellerfassung (Milliliter).
  static const List<double> waterQuickAmounts = <double>[100, 250, 500, 1000];

  Future<WaterLog> addWater({
    required LocalDate date,
    String? time,
    required double amountMl,
    String? note,
  }) async {
    if (amountMl <= 0 || !amountMl.isFinite) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Die Wassermenge muss größer als 0 sein.',
      );
    }
    if (amountMl > 20000) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Die Wassermenge übersteigt den plausiblen Bereich.',
      );
    }
    final now = _clock.nowUtc();
    final log = WaterLog(
      id: newId(),
      date: date,
      time: _validateTime(time),
      amountMl: roundTo(amountMl, 2),
      note: _trimOrNull(note),
      createdAt: now,
      updatedAt: now,
    );
    await _store.put(log);
    return log;
  }

  Future<WaterLog> updateWater({
    required String id,
    LocalDate? date,
    String? time,
    bool clearTime = false,
    double? amountMl,
    String? note,
    bool clearNote = false,
  }) async {
    final existing = _store.byId<WaterLog>(id);
    if (existing == null) {
      throw MorphHealthException(
        ErrorCodes.notFound,
        'Wassereintrag $id wurde nicht gefunden.',
      );
    }
    final nextAmount = amountMl ?? existing.amountMl;
    if (nextAmount <= 0 || nextAmount > 20000) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Die Wassermenge liegt außerhalb des zulässigen Bereichs.',
      );
    }
    final next = existing.copyWith(
      date: date ?? existing.date,
      time: clearTime ? null : (_validateTime(time) ?? existing.time),
      amountMl: roundTo(nextAmount, 2),
      note: clearNote ? null : (_trimOrNull(note) ?? existing.note),
      updatedAt: _clock.nowUtc(),
    );
    await _store.put(next);
    return next;
  }

  Future<void> deleteWater(String id) async {
    await _store.delete(id);
  }

  Future<CaffeineLog> addCaffeine({
    required LocalDate date,
    String? time,
    required double amountMg,
    String? label,
    String? note,
  }) async {
    if (amountMg <= 0 || !amountMg.isFinite || amountMg > 5000) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Die Koffeinmenge muss zwischen 0 und 5000 mg liegen.',
      );
    }
    final now = _clock.nowUtc();
    final log = CaffeineLog(
      id: newId(),
      date: date,
      time: _validateTime(time),
      amountMg: roundTo(amountMg, 2),
      label: _trimOrNull(label),
      note: _trimOrNull(note),
      createdAt: now,
      updatedAt: now,
    );
    await _store.put(log);
    return log;
  }

  Future<CaffeineLog> updateCaffeine({
    required String id,
    LocalDate? date,
    String? time,
    bool clearTime = false,
    double? amountMg,
    String? label,
    bool clearLabel = false,
    String? note,
    bool clearNote = false,
  }) async {
    final existing = _store.byId<CaffeineLog>(id);
    if (existing == null) {
      throw MorphHealthException(
        ErrorCodes.notFound,
        'Koffeineintrag $id wurde nicht gefunden.',
      );
    }
    final nextAmount = amountMg ?? existing.amountMg;
    if (nextAmount <= 0 || nextAmount > 5000) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Die Koffeinmenge liegt außerhalb des zulässigen Bereichs.',
      );
    }
    final next = existing.copyWith(
      date: date ?? existing.date,
      time: clearTime ? null : (_validateTime(time) ?? existing.time),
      amountMg: roundTo(nextAmount, 2),
      label: clearLabel ? null : (_trimOrNull(label) ?? existing.label),
      note: clearNote ? null : (_trimOrNull(note) ?? existing.note),
      updatedAt: _clock.nowUtc(),
    );
    await _store.put(next);
    return next;
  }

  Future<void> deleteCaffeine(String id) async {
    await _store.delete(id);
  }

  // ---------------------------------------------------------- Tageswerte

  /// Ernährungsangaben eines Tages.
  DayNutrition day(LocalDate date) => buildDayNutrition(
        date: date,
        entries: entriesOn(date),
        water: waterOn(date),
        caffeine: caffeineOn(date),
        goals: _settings.settings.goals,
      );

  /// Verlauf eines Nährstoffs über [days] Tage bis einschließlich [end].
  List<TrendPoint> nutrientTrend(
    Nutrient nutrient, {
    int days = 7,
    LocalDate? end,
  }) {
    final last = end ?? LocalDate.fromDateTime(_clock.now());
    final points = <TrendPoint>[];
    for (var i = days - 1; i >= 0; i--) {
      final date = last.addDays(-i);
      final entries = entriesOn(date);
      var known = 0;
      var sum = 0.0;
      for (final entry in entries) {
        if (entry.nutrients.knows(nutrient)) {
          known++;
          sum += entry.nutrients.valueOf(nutrient);
        }
      }
      points.add(TrendPoint(
        date: date,
        value: known == 0 ? null : roundNutrient(sum),
        knownEntries: known,
        totalEntries: entries.length,
      ));
    }
    return points;
  }

  /// Verlauf der Wasseraufnahme über [days] Tage.
  List<TrendPoint> waterTrend({int days = 7, LocalDate? end}) {
    final last = end ?? LocalDate.fromDateTime(_clock.now());
    final points = <TrendPoint>[];
    for (var i = days - 1; i >= 0; i--) {
      final date = last.addDays(-i);
      final logs = waterOn(date);
      points.add(TrendPoint(
        date: date,
        value: logs.isEmpty ? null : roundTo(logs.fold(0.0, (s, l) => s + l.amountMl), 2),
        knownEntries: logs.length,
        totalEntries: logs.length,
      ));
    }
    return points;
  }

  /// Verlauf der gesamten Koffeinaufnahme über [days] Tage.
  List<TrendPoint> caffeineTrend({int days = 7, LocalDate? end}) {
    final last = end ?? LocalDate.fromDateTime(_clock.now());
    final points = <TrendPoint>[];
    for (var i = days - 1; i >= 0; i--) {
      final date = last.addDays(-i);
      final summary = day(date);
      final hasData = summary.entries.isNotEmpty || summary.caffeine.isNotEmpty;
      points.add(TrendPoint(
        date: date,
        value: hasData ? roundTo(summary.caffeineTotalMg, 2) : null,
        knownEntries: summary.caffeine.length + summary.entries.length,
        totalEntries: summary.caffeine.length + summary.entries.length,
      ));
    }
    return points;
  }

  // ------------------------------------------------------------- Intern

  void _validateQuantity(double quantity) {
    if (!quantity.isFinite || quantity <= 0) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Die Menge muss größer als 0 sein.',
      );
    }
    if (quantity > maxQuantity) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Die Menge übersteigt den zulässigen Bereich ($maxQuantity).',
      );
    }
  }

  /// Prüft eine Uhrzeit und gibt sie bereinigt zurück (oder `null`).
  String? _validateTime(String? time) {
    if (time == null) return null;
    final trimmed = time.trim();
    if (trimmed.isEmpty) return null;
    if (!isValidLocalTime(trimmed)) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Ungültige Uhrzeit "$time" (erwartet HH:MM).',
      );
    }
    return trimmed;
  }

  void _validateBasis(
    NutrientMap? per100g,
    NutrientMap? per100ml,
    NutrientMap? perPortion,
  ) {
    for (final map in <NutrientMap?>[per100g, per100ml, perPortion]) {
      if (map == null) continue;
      for (final entry in map.entries) {
        if (!entry.value.isFinite || entry.value < 0) {
          throw MorphHealthException(
            ErrorCodes.invalidInput,
            'Nährwert ${entry.key.key} muss eine nichtnegative Zahl sein.',
          );
        }
      }
    }
  }

  void _validatePortion(double? grams, double? milliliters) {
    for (final value in <double?>[grams, milliliters]) {
      if (value != null && (!value.isFinite || value <= 0 || value > 10000)) {
        throw MorphHealthException(
          ErrorCodes.invalidInput,
          'Die Portionsgröße muss zwischen 0 und 10000 liegen.',
        );
      }
    }
  }

  static String? _trimOrNull(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static NutrientMap? _nullIfEmpty(NutrientMap? map) =>
      (map == null || map.isEmpty) ? null : map;
}
