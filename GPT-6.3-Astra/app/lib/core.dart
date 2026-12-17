import 'dart:convert';
import 'dart:math';

import 'nutrition.dart';

typedef Json = Map<String, dynamic>;

const areas = ['nutrition', 'cycle', 'weight', 'symptoms'];
const flows = ['spotting', 'light', 'medium', 'heavy'];
const goalKeys = ['water_ml', 'kcal', 'protein', 'carbs', 'fat'];
const maxBytes = 32 * 1024 * 1024;
final _random = Random.secure();
String uid() =>
    base64Url.encode(List.generate(15, (_) => _random.nextInt(256)));
String iso(DateTime d) => d.toIso8601String().substring(0, 10);
DateTime dateOf(String isoDate) => DateTime.parse(isoDate);
DateTime addDays(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);
String clockTime(DateTime d) => d.toIso8601String().substring(11, 16);
String fmt(num n, [int digits = 2]) {
  final s = n.toStringAsFixed(digits);
  return s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
}

double? number(String s) {
  final input = s.trim().replaceAll(',', '.');
  if (!RegExp(r'^[+-]?(?:\d+(?:\.\d*)?|\.\d+)$').hasMatch(input)) return null;
  final n = double.tryParse(input);
  return n != null && n.isFinite ? n : null;
}

String areaOf(Json entry) => switch (entry['kind']) {
  'symptom' => 'symptoms',
  'period' => 'cycle',
  'weight' => 'weight',
  _ => 'nutrition',
};
bool isOn(Json e, String date) {
  if (e['date'] == date) return true;
  return e['kind'] == 'period' &&
      date.compareTo(e['date']) >= 0 &&
      date.compareTo(e['end'] ?? iso(DateTime.now())) <= 0;
}

Json emptyDocument() => {
  'version': 1,
  'settings': {
    'language': 'de',
    'online': false,
    'forecast': true,
    'unit': 'kg',
    'visible': [...areas],
    'goals': <String, dynamic>{},
  },
  'foods': <Json>[],
  'entries': <Json>[],
};

final _ymd = RegExp(r'^(19|20|21)\d\d-\d\d-\d\d$');
final _hm = RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$');
bool validDate(dynamic value) {
  if (value is! String ||
      !_ymd.hasMatch(value) ||
      value.compareTo('2100-12-31') > 0) {
    return false;
  }
  final parsed = DateTime.tryParse('${value}T00:00:00Z');
  return parsed != null && iso(parsed) == value;
}

void _check(bool ok, String path) {
  if (!ok) throw FormatException(path);
}

bool _text(dynamic v, int max, {bool blank = false}) =>
    v is String &&
    v.length <= max &&
    (blank || v.trim().isNotEmpty) &&
    !v.contains('\u0000');
bool _range(dynamic n, [num min = 0.0001, num max = 1000000]) =>
    n is num && n.isFinite && n >= min && n <= max;
void _fields(
  Json obj,
  String path,
  List<String> required, [
  List<String> optional = const [],
]) {
  for (final key in required) {
    _check(obj.containsKey(key), '$path.$key');
  }
  _check(
    obj.keys.every((k) => required.contains(k) || optional.contains(k)),
    '$path.*',
  );
}

void _food(dynamic f, String path) {
  _check(f is Json, path);
  final food = f as Json;
  _fields(
    food,
    path,
    ['id', 'name', 'source', 'favorite', 'unit', 'nutrients'],
    ['brand', 'barcode', 'serving', 'density', 'estimated'],
  );
  _check(_text(food['id'], 128), '$path.id');
  _check(_text(food['name'], 300), '$path.name');
  _check(
    !food.containsKey('brand') || _text(food['brand'], 300, blank: true),
    '$path.brand',
  );
  _check(['custom', 'off'].contains(food['source']), '$path.source');
  if (food.containsKey('barcode') || food['source'] == 'off') {
    _check(
      food['barcode'] is String &&
          RegExp(r'^\d{4,24}$').hasMatch(food['barcode']),
      '$path.barcode',
    );
  }
  _check(food['favorite'] is bool, '$path.favorite');
  _check(['g', 'ml'].contains(food['unit']), '$path.unit');
  _check(
    !food.containsKey('serving') || _range(food['serving']),
    '$path.serving',
  );
  _check(
    !food.containsKey('density') || _range(food['density'], 0.001, 100),
    '$path.density',
  );
  _check(food['nutrients'] is Json, '$path.nutrients');
  final n = food['nutrients'] as Json;
  for (final k in n.keys) {
    _check(
      nutrientKeys.contains(k) && _range(n[k], 0, nutrientMax(k, food['unit'])),
      '$path.nutrients',
    );
  }
  if (food.containsKey('estimated')) {
    final list = food['estimated'];
    _check(
      list is List &&
          list.length <= nutrientKeys.length &&
          list.every(n.containsKey) &&
          list.toSet().length == list.length,
      '$path.estimated',
    );
  }
}

void _entry(Json e, String path, String? today) {
  const common = ['id', 'kind', 'date', 'time'];
  _check(_text(e['id'], 128), '$path.id');
  _check(validDate(e['date']), '$path.date');
  _check(e['time'] is String && _hm.hasMatch(e['time']), '$path.time');
  switch (e['kind']) {
    case 'meal':
      _fields(e, path, [...common, 'food', 'meal', 'unit', 'amount']);
      _check(
        ['breakfast', 'lunch', 'dinner', 'snack'].contains(e['meal']),
        '$path.meal',
      );
      _check(_range(e['amount']), '$path.amount');
      _food(e['food'], '$path.food');
      final food = e['food'] as Json;
      _check(
        e['unit'] == food['unit'] ||
            (e['unit'] == 'serving' && food.containsKey('serving')) ||
            (['g', 'ml'].contains(e['unit']) && food.containsKey('density')),
        '$path.unit',
      );
    case 'water' || 'caffeine':
      _fields(e, path, [...common, 'amount']);
      _check(_range(e['amount']), '$path.amount');
    case 'weight':
      _fields(e, path, [...common, 'kg']);
      _check(_range(e['kg'], 0.001, 2000), '$path.kg');
    case 'symptom':
      _fields(e, path, [...common, 'name', 'intensity', 'note']);
      _check(_text(e['name'], 150), '$path.name');
      _check(
        e['intensity'] is int && _range(e['intensity'], 0, 10),
        '$path.intensity',
      );
      _check(_text(e['note'], 10000, blank: true), '$path.note');
    case 'period':
      _fields(e, path, [...common, 'end', 'flow', 'note'], ['flows']);
      final start = e['date'] as String;
      final end = e['end'];
      _check(today == null || start.compareTo(today) <= 0, '$path.date');
      _check(
        end == null ||
            (validDate(end) &&
                start.compareTo(end) <= 0 &&
                (today == null || today.compareTo(end) >= 0) &&
                DateTime.parse(
                      '${end}T00:00Z',
                    ).difference(DateTime.parse('${start}T00:00Z')).inDays <
                    365),
        '$path.end',
      );
      _check(flows.contains(e['flow']), '$path.flow');
      _check(_text(e['note'], 10000, blank: true), '$path.note');
      if (e.containsKey('flows')) {
        final each = e['flows'];
        _check(each is Json, '$path.flows');
        for (final d in (each as Json).keys) {
          _check(
            validDate(d) &&
                start.compareTo(d) <= 0 &&
                (end == null || d.compareTo(end) <= 0) &&
                (today == null || today.compareTo(d) >= 0) &&
                flows.contains(each[d]),
            '$path.flows',
          );
        }
      }
    default:
      throw FormatException('$path.kind');
  }
}

String? validationError(Json doc, {DateTime? now}) {
  try {
    _fields(doc, 'document', ['version', 'settings', 'foods', 'entries']);
    _check(doc['version'] is int && doc['version'] == 1, 'version');
    _check(doc['settings'] is Json, 'settings');
    final s = doc['settings'] as Json;
    _fields(s, 'settings', [
      'language',
      'online',
      'forecast',
      'unit',
      'visible',
      'goals',
    ]);
    _check(['de', 'en'].contains(s['language']), 'settings.language');
    _check(['kg', 'lb'].contains(s['unit']), 'settings.unit');
    _check(s['online'] is bool && s['forecast'] is bool, 'settings');
    final visible = s['visible'];
    _check(
      visible is List &&
          visible.length <= areas.length &&
          visible.every(areas.contains) &&
          visible.toSet().length == visible.length,
      'settings.visible',
    );
    _check(s['goals'] is Json, 'settings.goals');
    for (final g in (s['goals'] as Json).entries) {
      _check(goalKeys.contains(g.key) && _range(g.value), 'settings.goals');
    }
    final today = now == null ? null : iso(now);
    final periods = <Json>[];
    for (final key in ['foods', 'entries']) {
      final list = doc[key];
      _check(list is List && list.length <= 100000, key);
      final ids = <String>{};
      for (var i = 0; i < list.length; i++) {
        final path = '$key[$i]';
        final record = list[i];
        _check(record is Json, path);
        if (key == 'foods') {
          _food(record, path);
        } else {
          _entry(record, path, today);
          if (record['kind'] == 'period') periods.add(record);
        }
        _check(ids.add(record['id']), '$path.id');
      }
    }
    periods.sort((a, b) => (a['date'] as String).compareTo(b['date']));
    for (var i = 1; i < periods.length; i++) {
      final end = periods[i - 1]['end'];
      _check(
        end != null && (periods[i]['date'] as String).compareTo(end) > 0,
        'periods.overlap',
      );
    }
    return null;
  } on FormatException catch (e) {
    return e.message;
  }
}

Json decodeDocument(List<int> data, {DateTime? now}) {
  if (data.length > maxBytes) throw const FormatException('size');
  final doc = jsonDecode(utf8.decode(data));
  if (doc is! Json) throw const FormatException('document');
  final error = validationError(doc, now: now);
  if (error != null) throw FormatException(error);
  return doc;
}

Json exampleDocument() {
  final food = <String, dynamic>{
    'id': 'f1',
    'name': 'Haferflocken',
    'unit': 'g',
    'serving': 50,
    'source': 'custom',
    'favorite': true,
    'nutrients': {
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
    'foods': [food],
    'entries': [
      {
        'id': 'a',
        'kind': 'meal',
        'date': '2024-04-04',
        'time': '08:10',
        'food': food,
        'amount': 1.5,
        'unit': 'serving',
        'meal': 'breakfast',
      },
      {
        'id': 'b',
        'kind': 'water',
        'date': '2024-04-04',
        'time': '08:10',
        'amount': 250,
      },
      {
        'id': 'c',
        'kind': 'caffeine',
        'date': '2024-04-04',
        'time': '12:00',
        'amount': 70,
      },
      {
        'id': 'd',
        'kind': 'weight',
        'date': '2024-04-04',
        'time': '07:00',
        'kg': 68.5,
      },
      {
        'id': 'e',
        'kind': 'symptom',
        'date': '2024-04-04',
        'time': '16:05',
        'name': 'Müdigkeit',
        'note': 'Nachmittags',
        'intensity': 4,
      },
      for (final m in ['02', '03', '04'])
        {
          'id': 'p$m',
          'kind': 'period',
          'date': '2024-$m-01',
          'time': '00:00',
          'end': '2024-$m-05',
          'flow': 'medium',
          'flows': {'2024-$m-05': 'light'},
          'note': '',
        },
    ],
  };
}
