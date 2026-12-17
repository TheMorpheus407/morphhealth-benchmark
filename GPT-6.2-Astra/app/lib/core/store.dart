import 'nutrition.dart';

const collections = [
  'foods',
  'meals',
  'drinks',
  'periods',
  'weights',
  'symptoms',
];
const areas = ['nutrition', 'cycle', 'weight', 'symptoms'];

Map<String, dynamic> emptyDocument() => <String, dynamic>{
  'format': 'morphhealth',
  'version': 1,
  'settings': <String, dynamic>{
    'language': 'de',
    'online': false,
    'goals': <String, dynamic>{},
    'visible': <String, dynamic>{for (final key in areas) key: true},
    'forecastEnabled': true,
    'weightUnit': 'kg',
  },
  for (final key in collections) key: <dynamic>[],
};

final _ymd = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final _hm = RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$');

bool isDiaryDate(Object? value) {
  if (value is! String || !_ymd.hasMatch(value)) return false;
  final date = DateTime.tryParse('${value}T12:00:00Z');
  return date != null &&
      date.year >= 1 &&
      date.toIso8601String().substring(0, 10) == value;
}

Never _invalid(String path) => throw FormatException('Invalid value at $path');

void validateDocument(Map<String, dynamic> doc) {
  if (doc['format'] != 'morphhealth' ||
      doc['version'] is! int ||
      doc['version'] != 1) {
    _invalid('format/version');
  }
  final s = doc['settings'];
  if (s is! Map) _invalid('settings');
  if (!['de', 'en'].contains(s['language'])) _invalid('settings.language');
  if (!['kg', 'lb'].contains(s['weightUnit'])) _invalid('settings.weightUnit');
  for (final flag in ['online', 'forecastEnabled']) {
    if (s[flag] is! bool) _invalid('settings.$flag');
  }
  final visible = s['visible'];
  if (visible is! Map || areas.any((area) => visible[area] is! bool)) {
    _invalid('settings.visible');
  }
  final goals = s['goals'];
  if (goals is! Map) _invalid('settings.goals');
  validateGoals(goals);
  final weights = <String>{};
  final periods = <Map>[];
  for (final collection in collections) {
    final entries = doc[collection];
    if (entries is! List) _invalid(collection);
    final ids = <String>{};
    for (var i = 0; i < entries.length; i++) {
      final row = entries[i];
      final path = '$collection[$i]';
      if (row is! Map) _invalid(path);
      final id = row['id'];
      if (id is! String || id.trim().isEmpty || !ids.add(id)) {
        _invalid('$path.id');
      }
      if (collection != 'foods' && !isDiaryDate(row['date'])) {
        _invalid('$path.date');
      }
      if (['meals', 'drinks', 'symptoms'].contains(collection)) {
        if (row['time'] is! String || !_hm.hasMatch(row['time'])) {
          _invalid('$path.time');
        }
      }
      if (['foods', 'meals', 'drinks'].contains(collection)) {
        try {
          validateNutritionRow(collection, row);
        } on FormatException catch (e) {
          throw FormatException('$path: ${e.message}');
        }
      } else if (collection == 'weights') {
        final kg = row['kg'];
        if (kg is! num || !kg.isFinite || kg <= 0) _invalid('$path.kg');
        if (!weights.add(row['date'])) _invalid('$path.date (duplicate)');
      } else {
        if (row['note'] != null && row['note'] is! String) {
          _invalid('$path.note');
        }
        if (collection == 'symptoms') {
          final name = row['name'];
          final strength = row['intensity'];
          if (name is! String || name.trim().isEmpty) _invalid('$path.name');
          if (strength is! int || strength < 0 || strength > 10) {
            _invalid('$path.intensity');
          }
        } else if (collection == 'periods') {
          final end = row['end'];
          if (end != null &&
              (!isDiaryDate(end) ||
                  (end as String).compareTo(row['date']) < 0)) {
            _invalid('$path.end');
          }
          if (!['spotting', 'light', 'medium', 'heavy'].contains(row['flow'])) {
            _invalid('$path.flow');
          }
          periods.add(row);
        }
      }
    }
  }
  periods.sort((a, b) => (a['date'] as String).compareTo(b['date']));
  for (var i = 1; i < periods.length; i++) {
    final prevEnd = periods[i - 1]['end'] as String?;
    if (prevEnd == null || prevEnd.compareTo(periods[i]['date']) >= 0) {
      _invalid('periods (overlap)');
    }
  }
}

Map<String, int> recordCounts(Map<String, dynamic> doc) => {
  for (final name in collections) name: (doc[name] as List).length,
};

Map<String, dynamic> exampleDocument() {
  final food = <String, dynamic>{
    'id': 'f1',
    'name': 'Haferflocken',
    'baseUnit': 'g',
    'source': 'custom',
    'nutrients': {
      'kcal': 370,
      'protein': 13.5,
      'carbs': 58.7,
      'fat': 7,
      'fiber': 10,
    },
    'portion': 45,
    'favorite': true,
  };
  return emptyDocument()..addAll({
    'foods': [food],
    'meals': [
      {
        'id': 'm1',
        'date': '2026-06-21',
        'time': '08:30',
        'meal': 'breakfast',
        'amount': 1,
        'unit': 'portion',
        'food': Map.of(food),
      },
    ],
    'drinks': [
      {
        'id': 'd1',
        'date': '2026-06-21',
        'time': '08:30',
        'kind': 'water',
        'amount': 250,
      },
    ],
    'periods': [
      {
        'id': 'p1',
        'date': '2026-04-25',
        'end': '2026-04-29',
        'flow': 'medium',
        'note': '',
      },
      {
        'id': 'p2',
        'date': '2026-05-22',
        'end': '2026-05-26',
        'flow': 'light',
        'note': '',
      },
      {
        'id': 'p3',
        'date': '2026-06-21',
        'end': '2026-06-25',
        'flow': 'medium',
        'note': '',
      },
    ],
    'weights': [
      {'id': 'w1', 'date': '2026-06-21', 'kg': 70.5},
    ],
    'symptoms': [
      {
        'id': 's1',
        'date': '2026-06-21',
        'time': '19:30',
        'name': 'Müdigkeit',
        'intensity': 3,
        'note': '',
      },
    ],
  });
}
