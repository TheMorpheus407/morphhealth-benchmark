import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core.dart';
import 'nutrition.dart';

const foodBase = String.fromEnvironment(
  'FOOD_BASE',
  defaultValue: 'https://world.openfoodfacts.org',
);
const foodAgent = String.fromEnvironment(
  'FOOD_AGENT',
  defaultValue: 'MorphHealth/1.0-rc3 (Android)',
);
const _storage = MethodChannel('morphhealth/storage');
final messages = GlobalKey<ScaffoldMessengerState>();

Uint8List _encode(Json doc) {
  final error = validationError(doc);
  if (error != null) throw FormatException(error);
  final bytes = utf8.encode(jsonEncode(doc));
  if (bytes.length > maxBytes) throw const FormatException('size');
  return bytes;
}

Json _read(Uint8List data) => decodeDocument(data);
Json _import(Uint8List data) => decodeDocument(data, now: DateTime.now());

class AndroidStorage {
  Future<Json> load() async {
    final data = await _storage.invokeMethod<Uint8List>('load');
    return data == null ? emptyDocument() : compute(_read, data);
  }

  Future<void> persist(Json doc) async {
    final bytes = await compute(_encode, doc);
    await _storage.invokeMethod('save', bytes);
  }

  Future<void> erase() => _storage.invokeMethod('erase');
  Future<bool> export(Json document, String? pass) async {
    final bytes = await compute(_encode, document);
    return await _storage.invokeMethod<Uint8List>('document', {
          'bytes': bytes,
          'pass': pass,
        }) !=
        null;
  }

  Future<Json?> read(String? pass) async {
    final bytes = await _storage.invokeMethod<Uint8List>('document', {
      'pass': pass,
    });
    return bytes == null ? null : compute(_import, bytes);
  }
}

class JournalScope extends InheritedNotifier<Journal> {
  const JournalScope({
    super.key,
    required Journal journal,
    required super.child,
  }) : super(notifier: journal);
}

class Journal extends ChangeNotifier {
  final AndroidStorage? storage;
  Journal(this._doc, {this.storage});
  static Journal of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<JournalScope>()!.notifier!;
  final api = FoodApi(foodBase, foodAgent);
  Json _doc;
  Json get document => _doc;
  Json get settings => _doc['settings'];
  bool get en => settings['language'] == 'en';
  String t(String de, String en) => this.en ? en : de;
  bool visible(String area) => settings['visible'].contains(area);
  List<Json> get entries => (_doc['entries'] as List).cast<Json>();
  List<Json> get foods => (_doc['foods'] as List).cast<Json>();
  DateTime _day = DateUtils.dateOnly(DateTime.now());
  DateTime get day => _day;
  String get date => iso(day);
  void select(DateTime d) {
    if (!validDate(iso(d))) return;
    _day = DateUtils.dateOnly(d);
    notifyListeners();
  }

  Map<String, List<Json>>? _byDay;
  List<Json>? _periods;
  List<Json> get periods =>
      _periods ??= entries.where((e) => e['kind'] == 'period').toList();
  Map<String, List<Json>> _index() {
    final byDay = <String, List<Json>>{};
    for (final e in entries) {
      if (e['kind'] != 'period') (byDay[e['date']] ??= []).add(e);
    }
    return byDay;
  }

  List<Json> on(String date) {
    final byDay = (_byDay ??= _index());
    final order = byDay[date]?.asMap().map((i, e) => MapEntry(e, i));
    return <Json>[
      ...?byDay[date],
      for (final e in periods)
        if (isOn(e, date)) e,
    ]..sort((a, b) {
      final time = (b['time'] as String).compareTo(a['time']);
      return time != 0 ? time : (order?[b] ?? -1).compareTo(order?[a] ?? -1);
    });
  }

  List<Json> _replace(List<Json> list, Json item) {
    final copy = [...list];
    final index = copy.indexWhere((e) => e['id'] == item['id']);
    if (index < 0) {
      copy.add(item);
    } else {
      copy[index] = item;
    }
    return copy;
  }

  Future<bool> save(Json entry, {Json? food}) => _commit(
    () => {
      ..._doc,
      'entries': _replace(entries, entry),
      if (food != null) 'foods': _replace(foods, food),
    },
  );
  Future<bool> saveFood(Json food) =>
      _commit(() => {..._doc, 'foods': _replace(foods, food)});
  Future<bool> removeFood(String id) => _commit(
    () => {..._doc, 'foods': foods.where((f) => f['id'] != id).toList()},
  );
  Future<bool> remove(String id) => _commit(
    () => {..._doc, 'entries': entries.where((e) => e['id'] != id).toList()},
  );
  Future<bool> setVisible(String area, bool v) => _commit(
    () => {
      ..._doc,
      'settings': {
        ...settings,
        'visible': [
          for (final a in areas)
            if (a == area ? v : visible(a)) a,
        ],
      },
    },
  );
  Future<bool> configure(Json patch) => _commit(
    () => {
      ..._doc,
      'settings': {...settings, ...patch},
    },
  );
  int revision = 0;
  Future<bool> replace(Json document) => _commit(() => document, reset: true);
  Future<bool> erase() => _commit(emptyDocument, erase: true, reset: true);

  // Queue rapid additions. Each transaction reads the last durable state,
  // and a failed write leaves both the index and the visible state intact.
  Future<void> _tail = Future.value();
  Future<bool> _commit(
    Json Function() change, {
    bool erase = false,
    bool reset = false,
  }) {
    final pending = _tail.then((_) async {
      try {
        final next = change();
        if (erase) {
          await storage?.erase();
        } else if (storage != null) {
          await storage!.persist(next);
        } else {
          _encode(next);
        }
        _doc = next;
        _byDay = null;
        _periods = null;
        if (reset) {
          revision++;
          _day = DateUtils.dateOnly(DateTime.now());
        }
        notifyListeners();
        return true;
      } catch (error) {
        final text = error is FormatException
            ? t(
                'Ungültige Daten oder Größenlimit erreicht.',
                'Invalid data or size limit reached.',
              )
            : t(
                'Speichern fehlgeschlagen. Speicherplatz prüfen.',
                'Could not save. Check free space.',
              );
        messages.currentState?.showSnackBar(SnackBar(content: Text(text)));
        return false;
      }
    });
    _tail = pending.then((_) {});
    return pending;
  }
}
