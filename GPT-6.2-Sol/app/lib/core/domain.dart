import 'dart:math' as math;

typedef Json = Map<String, dynamic>;

class Nutrient {
  const Nutrient(this.key, this.de, this.en, this.unit);

  final String key;
  final String de;
  final String en;
  final String unit;
}

const nutrients = <Nutrient>[
  Nutrient('kcal', 'Energie', 'Energy', 'kcal'),
  Nutrient('protein', 'Protein', 'Protein', 'g'),
  Nutrient('carbs', 'Kohlenhydrate', 'Carbohydrates', 'g'),
  Nutrient('fat', 'Fett', 'Fat', 'g'),
  Nutrient('saturatedFat', 'Gesättigte Fettsäuren', 'Saturated fat', 'g'),
  Nutrient('sugar', 'Zucker', 'Sugars', 'g'),
  Nutrient('fiber', 'Ballaststoffe', 'Fibre', 'g'),
  Nutrient('salt', 'Salz', 'Salt', 'g'),
  Nutrient('sodium', 'Natrium', 'Sodium', 'mg'),
  Nutrient('caffeine', 'Koffein', 'Caffeine', 'mg'),
  Nutrient('vitaminA', 'Vitamin A', 'Vitamin A', 'µg'),
  Nutrient('vitaminC', 'Vitamin C', 'Vitamin C', 'mg'),
  Nutrient('vitaminD', 'Vitamin D', 'Vitamin D', 'µg'),
  Nutrient('vitaminE', 'Vitamin E', 'Vitamin E', 'mg'),
  Nutrient('vitaminK', 'Vitamin K', 'Vitamin K', 'µg'),
  Nutrient('vitaminB1', 'Vitamin B1', 'Vitamin B1', 'mg'),
  Nutrient('vitaminB2', 'Vitamin B2', 'Vitamin B2', 'mg'),
  Nutrient('vitaminB3', 'Vitamin B3', 'Vitamin B3', 'mg'),
  Nutrient('vitaminB5', 'Vitamin B5', 'Vitamin B5', 'mg'),
  Nutrient('vitaminB6', 'Vitamin B6', 'Vitamin B6', 'mg'),
  Nutrient('vitaminB7', 'Vitamin B7', 'Vitamin B7', 'µg'),
  Nutrient('vitaminB9', 'Vitamin B9', 'Vitamin B9', 'µg'),
  Nutrient('vitaminB12', 'Vitamin B12', 'Vitamin B12', 'µg'),
  Nutrient('calcium', 'Kalzium', 'Calcium', 'mg'),
  Nutrient('iron', 'Eisen', 'Iron', 'mg'),
  Nutrient('magnesium', 'Magnesium', 'Magnesium', 'mg'),
  Nutrient('potassium', 'Kalium', 'Potassium', 'mg'),
  Nutrient('zinc', 'Zink', 'Zinc', 'mg'),
  Nutrient('selenium', 'Selen', 'Selenium', 'µg'),
  Nutrient('iodine', 'Jod', 'Iodine', 'µg'),
  Nutrient('phosphorus', 'Phosphor', 'Phosphorus', 'mg'),
];

const mealKeys = ['breakfast', 'lunch', 'dinner', 'snack'];
const flowKeys = ['spotting', 'light', 'medium', 'heavy'];
const areaKeys = ['nutrition', 'cycle', 'weight', 'symptoms'];
const goalKeys = ['water', 'kcal', 'protein', 'carbs', 'fat'];

final _nutrientKeys = {for (final nutrient in nutrients) nutrient.key};
final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final _timePattern = RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$');
final _barcodePattern = RegExp(r'^\d{1,32}$');

bool isBarcode(String value) => _barcodePattern.hasMatch(value);

String dayString(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Parses a civil date onto UTC midnight for day arithmetic independent of DST.
DateTime parseDay(Object? value) {
  if (value is! String ||
      !_datePattern.hasMatch(value) ||
      value.startsWith('0000')) {
    throw const FormatException('Expected a date in YYYY-MM-DD format.');
  }
  final date = DateTime.tryParse('${value}T00:00:00Z');
  if (date == null || dayString(date) != value) {
    throw FormatException('Invalid date: $value.');
  }
  return date;
}

List<Json> rowsOf(Json document, String key) =>
    (document[key] as List).cast<Json>();

Json emptyDocument() => {
  'schemaVersion': 1,
  'foods': <Json>[],
  'entries': <Json>[],
  'drinks': <Json>[],
  'periods': <Json>[],
  'symptoms': <Json>[],
  'weights': <Json>[],
  'settings': <String, dynamic>{
    'language': 'de',
    'onlineFood': true,
    'weightUnit': 'kg',
    'show': <String, dynamic>{for (final area in areaKeys) area: true},
    'goals': <String, dynamic>{},
    'favoriteFoodIds': <String>[],
    'showForecast': true,
  },
};

Json exampleDocument() {
  final food = <String, dynamic>{
    'id': 'example-food',
    'name': 'Oats',
    'source': 'custom',
    'basis': 'g',
    'portionAmount': 40,
    'nutrients': <String, dynamic>{
      'kcal': 370,
      'protein': 13,
      'carbs': 60,
      'fat': 7,
      'fiber': 10,
      'iron': 4,
    },
  };
  return {
    ...emptyDocument(),
    'foods': <Json>[food],
    'entries': <Json>[
      {
        'id': 'example-breakfast',
        'food': food,
        'amount': 1.5,
        'unit': 'portion',
        'date': '2026-09-20',
        'time': '08:15',
        'meal': 'breakfast',
      },
    ],
    'drinks': <Json>[
      {
        'id': 'example-water',
        'kind': 'water',
        'amount': 250,
        'date': '2026-09-20',
      },
      {
        'id': 'example-caffeine',
        'kind': 'caffeine',
        'amount': 80,
        'date': '2026-09-20',
        'time': '08:15',
      },
    ],
    'periods': <Json>[
      {
        'id': 'example-period-1',
        'start': '2026-07-25',
        'end': '2026-07-29',
        'flows': {'2026-07-25': 'medium'},
      },
      {
        'id': 'example-period-2',
        'start': '2026-08-22',
        'end': '2026-08-26',
        'flows': {'2026-08-21': 'spotting', '2026-08-22': 'light'},
      },
      {
        'id': 'example-period-3',
        'start': '2026-09-20',
        'end': null,
        'flows': {'2026-09-20': 'light'},
        'note': 'Example note',
      },
    ],
    'symptoms': <Json>[
      {
        'id': 'example-symptom',
        'name': 'Cramps',
        'intensity': 3,
        'date': '2026-09-20',
        'time': '17:50',
        'note': 'Example note',
      },
    ],
    'weights': <Json>[
      {'id': 'example-weight', 'kg': 70.5, 'date': '2026-09-20'},
    ],
  };
}

/// Validates and copies an exchange document before a store is replaced.
Json parseDocument(Object? value) {
  final raw = _object(value, 'document');
  if (raw['schemaVersion'] != 1) {
    throw const FormatException('Unsupported schemaVersion.');
  }

  return {
    'schemaVersion': 1,
    'foods': _list(raw, 'foods', _food),
    'entries': _list(raw, 'entries', _entry),
    'drinks': _list(raw, 'drinks', _drink),
    'periods': _list(raw, 'periods', _period),
    'symptoms': _list(raw, 'symptoms', _symptom),
    'weights': _list(raw, 'weights', _weight),
    'settings': _settings(raw['settings']),
  };
}

Json _object(Object? value, String path) {
  if (value is! Map<String, dynamic>) {
    throw FormatException('$path must be a JSON object.');
  }
  return value;
}

List<Json> _list(Json raw, String key, Json Function(Json, String) extract) {
  final values = raw[key];
  if (values is! List) {
    throw FormatException('$key must be a JSON array.');
  }
  final ids = <String>{};
  return [
    for (var index = 0; index < values.length; index++)
      _record(values[index], '$key[$index]', extract, ids),
  ];
}

Json _record(
  Object? value,
  String path,
  Json Function(Json, String) extract,
  Set<String> ids,
) {
  final raw = _object(value, path);
  final id = _string(raw['id'], '$path.id', max: 160);
  if (!ids.add(id)) {
    throw FormatException('$path repeats an ID.');
  }
  return {'id': id, ...extract(raw, path)};
}

String _string(Object? value, String path, {int max = 400}) {
  if (value is! String || value.trim().isEmpty || value.length > max) {
    throw FormatException(
      '$path must be non-empty text up to $max characters.',
    );
  }
  return value;
}

String _enum(Object? value, Iterable<String> choices, String path) {
  if (value is! String || !choices.contains(value)) {
    throw FormatException('$path must be one of ${choices.join(', ')}.');
  }
  return value;
}

num _number(Object? value, String path, {bool positive = false}) {
  if (value is! num ||
      !value.isFinite ||
      value < 0 ||
      (positive && value == 0) ||
      value > 1e12) {
    final lower = positive ? 'greater than zero' : 'non-negative';
    throw FormatException('$path must be finite, $lower, and at most 1e12.');
  }
  return value;
}

bool _bool(Object? value, String path) {
  if (value is! bool) {
    throw FormatException('$path must be a boolean.');
  }
  return value;
}

String _day(Object? value, String path) {
  try {
    return dayString(parseDay(value));
  } on FormatException {
    throw FormatException('$path must be a valid date in YYYY-MM-DD format.');
  }
}

String _time(Object? value, String path) {
  if (value is! String || !_timePattern.hasMatch(value)) {
    throw FormatException('$path must be a time in HH:MM format.');
  }
  return value;
}

String _barcode(Object? value, String path) {
  if (value is! String || !isBarcode(value)) {
    throw FormatException('$path must be a string of 1 to 32 digits.');
  }
  return value;
}

Json _food(Json raw, String path) {
  final values = _object(raw['nutrients'], '$path.nutrients');
  return {
    'name': _string(raw['name'], '$path.name'),
    'source': _enum(raw['source'], ['custom', 'off'], '$path.source'),
    'basis': _enum(raw['basis'], ['g', 'ml'], '$path.basis'),
    if (raw['brand'] != null) 'brand': _string(raw['brand'], '$path.brand'),
    if (raw['barcode'] != null)
      'barcode': _barcode(raw['barcode'], '$path.barcode'),
    if (raw['portionAmount'] != null)
      'portionAmount': _number(
        raw['portionAmount'],
        '$path.portionAmount',
        positive: true,
      ),
    if (raw['density'] != null)
      'density': _number(raw['density'], '$path.density', positive: true),
    'nutrients': <String, dynamic>{
      for (final value in values.entries)
        _enum(value.key, _nutrientKeys, '$path.nutrients key'): _number(
          value.value,
          '$path.nutrients.${value.key}',
        ),
    },
  };
}

Json _entry(Json raw, String path) {
  final foodRaw = _object(raw['food'], '$path.food');
  final food = <String, dynamic>{
    'id': _string(foodRaw['id'], '$path.food.id', max: 160),
    ..._food(foodRaw, '$path.food'),
  };
  final unit = _enum(raw['unit'], supportedFoodUnits(food), '$path.unit');
  final entry = <String, dynamic>{
    'food': food,
    'amount': _number(raw['amount'], '$path.amount', positive: true),
    'unit': unit,
    'date': _day(raw['date'], '$path.date'),
    if (raw['time'] != null) 'time': _time(raw['time'], '$path.time'),
    'meal': _enum(raw['meal'], mealKeys, '$path.meal'),
  };
  if (_entryFactor(entry) > 1e30) {
    throw FormatException('$path contains a quantity too large to calculate.');
  }
  return entry;
}

Json _drink(Json raw, String path) => {
  'kind': _enum(raw['kind'], ['water', 'caffeine'], '$path.kind'),
  'amount': _number(raw['amount'], '$path.amount', positive: true),
  'date': _day(raw['date'], '$path.date'),
  if (raw['time'] != null) 'time': _time(raw['time'], '$path.time'),
};

Json _period(Json raw, String path) {
  final start = _day(raw['start'], '$path.start');
  final end = raw['end'] == null ? null : _day(raw['end'], '$path.end');
  if (end != null && end.compareTo(start) < 0) {
    throw FormatException('$path.end must be on or after start.');
  }
  final flows = _object(raw['flows'], '$path.flows');
  return {
    'start': start,
    'end': end,
    'flows': <String, dynamic>{
      for (final entry in flows.entries)
        _day(entry.key, '$path.flows key'): _enum(
          entry.value,
          flowKeys,
          '$path.flows.${entry.key}',
        ),
    },
    if (raw['note'] != null)
      'note': _string(raw['note'], '$path.note', max: 10000),
  };
}

Json _symptom(Json raw, String path) {
  final intensity = raw['intensity'];
  if (intensity is! int || intensity < 0 || intensity > 10) {
    throw FormatException('$path.intensity must be an integer from 0 to 10.');
  }
  return {
    'name': _string(raw['name'], '$path.name'),
    'intensity': intensity,
    'date': _day(raw['date'], '$path.date'),
    if (raw['time'] != null) 'time': _time(raw['time'], '$path.time'),
    if (raw['note'] != null)
      'note': _string(raw['note'], '$path.note', max: 10000),
  };
}

Json _weight(Json raw, String path) => {
  'kg': _number(raw['kg'], '$path.kg', positive: true),
  'date': _day(raw['date'], '$path.date'),
};

Json _settings(Object? value) {
  final raw = _object(value, 'settings');
  final defaults = emptyDocument()['settings'] as Json;
  final goals = _object(raw['goals'] ?? defaults['goals'], 'settings.goals');
  final show = _object(raw['show'] ?? defaults['show'], 'settings.show');
  final favorites = raw['favoriteFoodIds'] ?? defaults['favoriteFoodIds'];
  if (favorites is! List) {
    throw const FormatException(
      'settings.favoriteFoodIds must be a JSON array.',
    );
  }
  return {
    'language': _enum(raw['language'] ?? defaults['language'], [
      'de',
      'en',
    ], 'settings.language'),
    'onlineFood': _bool(
      raw['onlineFood'] ?? defaults['onlineFood'],
      'settings.onlineFood',
    ),
    'weightUnit': _enum(raw['weightUnit'] ?? defaults['weightUnit'], [
      'kg',
      'lb',
    ], 'settings.weightUnit'),
    'show': <String, dynamic>{
      for (final area in areaKeys)
        area: _bool(show[area] ?? true, 'settings.show.$area'),
    },
    'goals': <String, dynamic>{
      for (final goal in goals.entries)
        _enum(goal.key, goalKeys, 'settings.goals key'): _number(
          goal.value,
          'settings.goals.${goal.key}',
          positive: true,
        ),
    },
    'favoriteFoodIds': {
      for (final id in favorites)
        _string(id, 'settings.favoriteFoodIds entry', max: 160),
    }.toList(),
    'showForecast': _bool(
      raw['showForecast'] ?? defaults['showForecast'],
      'settings.showForecast',
    ),
  };
}

List<String> supportedFoodUnits(Json food) => [
  if (food['basis'] == 'g' || food['density'] != null) 'g',
  if (food['basis'] == 'ml' || food['density'] != null) 'ml',
  if (food['portionAmount'] != null) 'portion',
];

num _entryFactor(Json entry) {
  final food = entry['food'] as Json;
  final amount = entry['amount'] as num;
  final unit = entry['unit'] as String;
  if (unit == food['basis']) return amount / 100;
  if (unit == 'portion') return amount * (food['portionAmount'] as num) / 100;
  final density = food['density'] as num;
  return unit == 'ml' ? amount * density / 100 : amount / density / 100;
}

Json entryNutrients(Json entry) {
  final food = entry['food'] as Json;
  final values = food['nutrients'] as Json;
  final factor = _entryFactor(entry);
  return {
    for (final value in values.entries)
      value.key: (value.value as num) * factor,
  };
}

Json nutritionDay(Json document, String date) {
  parseDay(date);
  final totals = <String, num>{};
  final entries = <Json>[];
  for (final entry in rowsOf(document, 'entries')) {
    if (entry['date'] != date) continue;
    final values = entryNutrients(entry);
    entries.add({...entry, 'nutrients': values});
    for (final nutrient in values.entries) {
      totals.update(
        nutrient.key,
        (previous) => previous + (nutrient.value as num),
        ifAbsent: () => nutrient.value as num,
      );
    }
  }

  num water = 0;
  num caffeine = 0;
  final drinks = <Json>[];
  for (final drink in rowsOf(document, 'drinks')) {
    if (drink['date'] != date) continue;
    drinks.add(drink);
    if (drink['kind'] == 'water') {
      water += drink['amount'] as num;
    } else {
      caffeine += drink['amount'] as num;
    }
  }
  if (caffeine > 0) {
    totals.update(
      'caffeine',
      (value) => value + caffeine,
      ifAbsent: () => caffeine,
    );
  }
  final goals = (document['settings'] as Json)['goals'] as Json;
  return {
    'date': date,
    'entries': entries,
    'drinks': drinks,
    'totals': totals,
    'waterMl': water,
    'loggedCaffeineMg': caffeine,
    'goals': {...goals},
  };
}

List<Json> periodsForDay(Json doc, String date, {String? today}) => [
  for (final period in rowsOf(doc, 'periods'))
    if (_periodCoversDay(period, date, today)) period,
];

bool _periodCoversDay(Json period, String date, String? today) {
  if ((period['flows'] as Json).containsKey(date)) return true;
  final start = period['start'] as String;
  final end = period['end'] as String? ?? today ?? dayString(DateTime.now());
  return start.compareTo(date) <= 0 && end.compareTo(date) >= 0;
}

const minimumForecastIntervals = 1;
const maxForecastIntervals = 6;

Json cycleForecast(Json document, String on, {String? today}) {
  final viewDay = parseDay(on);
  if (today != null) parseDay(today);
  final settings = document['settings'] as Json;
  if (settings['showForecast'] == false) {
    return {'on': on, 'status': 'disabled', 'sampleCount': 0};
  }
  final cutoff = today != null && today.compareTo(on) < 0 ? today : on;
  final starts = {
    for (final period in rowsOf(document, 'periods'))
      if ((period['start'] as String).compareTo(cutoff) <= 0)
        period['start'] as String,
  }.toList()..sort();
  final startsUsed = starts
      .skip(math.max(0, starts.length - maxForecastIntervals - 1))
      .map(parseDay)
      .toList();
  final intervals = [
    for (var index = 1; index < startsUsed.length; index++)
      startsUsed[index].difference(startsUsed[index - 1]).inDays,
  ];
  if (intervals.length < minimumForecastIntervals) {
    return {
      'on': on,
      'status': 'insufficient_history',
      'sampleCount': intervals.length,
    };
  }

  final median = _median(intervals);
  final cycleDays = median.round();
  final deviation = _median(
    intervals.map((days) => (days - median).abs()).toList(),
  );
  final variation = math.max(
    intervals.length < 3 ? 5 : 2,
    (deviation * 1.4826).ceil(),
  );
  final latestStart = startsUsed.last;
  final estimate = _forecastDay(latestStart, cycleDays);
  final earliest = _forecastDay(
    latestStart,
    math.max(1, cycleDays - variation),
  );
  final latest = _forecastDay(latestStart, cycleDays + variation);
  return {
    'on': on,
    'status': 'estimate',
    'sampleCount': intervals.length,
    'cycleDays': cycleDays,
    'variationDays': variation,
    'lastStart': dayString(latestStart),
    'start': dayString(estimate),
    'earliest': dayString(earliest),
    'latest': dayString(latest),
    'overdue': viewDay.isAfter(latest),
  };
}

DateTime _forecastDay(DateTime start, int offset) {
  final date = start.add(Duration(days: offset));
  return date.year > 9999 ? DateTime.utc(9999, 12, 31) : date;
}

double _median(List<num> values) {
  final sorted = values.toList()..sort();
  final middle = sorted.length ~/ 2;
  if (sorted.length.isOdd) return sorted[middle].toDouble();
  return (sorted[middle - 1] + sorted[middle]) / 2;
}
