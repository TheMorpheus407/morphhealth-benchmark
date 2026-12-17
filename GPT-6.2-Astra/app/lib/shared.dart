import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const forest = Color(0xFF21453D);
const paper = Color(0xFFF8F8F2);
const ink = Color(0xFF21372F);
const muted = Color(0xFF52685B);
const edge = Color(0xFFDCE2D5);

typedef Document = Map<String, dynamic>;
typedef SaveDocument = Future<void> Function(Document);

class AppModel extends ChangeNotifier {
  AppModel(
    this._doc,
    this.save, {
    this.foodBase = const String.fromEnvironment(
      'FOOD_BASE',
      defaultValue: 'https://world.openfoodfacts.org',
    ),
    this.foodAgent = const String.fromEnvironment(
      'FOOD_AGENT',
      defaultValue: 'MorphHealth/1.0 (local Android journal)',
    ),
  });
  Document _doc;
  int _replacementCount = 0;
  int get replacementCount => _replacementCount;
  final SaveDocument save;
  final String foodBase, foodAgent;
  Future<void> _pending = Future.value();
  static AppModel of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ModelScope>()!.notifier!;
  Document get doc => _doc;
  Document get settings => doc['settings'];
  bool get en => settings['language'] == 'en';
  String t(String de, String enText) => en ? enText : de;
  List<Document> rows(String collection) =>
      (doc[collection] as List).cast<Document>();
  Future<void> _write(
    Document Function(Document) transform, {
    bool replacement = false,
  }) {
    final next = _pending.then((_) async {
      final result = transform(_doc);
      await save(result);
      _doc = result;
      if (replacement) _replacementCount++;
      notifyListeners();
    });
    _pending = next.catchError((Object _) {});
    return next;
  }

  Future<void> put(String collection, Document row) => _write((d) {
    final entries = List<Document>.of(rows(collection));
    final i = entries.indexWhere((e) => e['id'] == row['id']);
    if (i < 0) {
      entries.add(row);
    } else {
      entries[i] = row;
    }
    return {...d, collection: entries};
  });
  Future<void> remove(String collection, String id) => _write(
    (d) => {
      ...d,
      collection: rows(collection).where((r) => r['id'] != id).toList(),
    },
  );
  Future<void> replace(Document doc) => _write((_) => doc, replacement: true);
  Future<void> preferences(Document patch) => _write(
    (d) => {
      ...d,
      'settings': {
        ...settings,
        ...patch,
        if (patch.containsKey('visible'))
          'visible': {
            ...settings['visible'] as Map,
            ...patch['visible'] as Map,
          },
      },
    },
  );
}

Future<void> updatePreferences(BuildContext context, Document patch) async {
  final m = AppModel.of(context);
  try {
    await m.preferences(patch);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            m.t(
              'Die Einstellung konnte nicht gespeichert werden.',
              'Could not save this setting.',
            ),
          ),
        ),
      );
    }
  }
}

class ModelScope extends InheritedNotifier<AppModel> {
  const ModelScope({super.key, required AppModel model, required super.child})
    : super(notifier: model);
}

final _random = math.Random.secure();
String newId() => List.generate(
  16,
  (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String offsetDay(String date, int delta) {
  final d = DateTime.parse(date);
  final target = DateTime.utc(d.year, d.month, d.day + delta);
  if (target.year < 1) return '0001-01-01';
  if (target.year > 9999) return '9999-12-31';
  return dateKey(target);
}

String nowTime() => DateFormat('HH:mm').format(DateTime.now());
String displayDate(BuildContext context, String date) =>
    MaterialLocalizations.of(context).formatShortDate(DateTime.parse(date));
Future<String?> pickDay(BuildContext context, String date) async {
  final initial = DateTime.parse(date);
  final result = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(math.min(1900, initial.year)),
    lastDate: DateTime(math.max(2200, initial.year), 12, 31),
  );
  return result == null ? null : dateKey(result);
}

Future<String?> pickClock(BuildContext context, String time) async {
  final parts = time.split(':');
  final result = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(
      hour: int.parse(parts.first),
      minute: int.parse(parts.last),
    ),
  );
  return result == null
      ? null
      : '${result.hour.toString().padLeft(2, '0')}:${result.minute.toString().padLeft(2, '0')}';
}

ThemeData journalTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: forest,
        brightness: Brightness.light,
      ).copyWith(
        primary: forest,
        onPrimary: Colors.white,
        primaryContainer: const Color(0xFFDCEBCB),
        onPrimaryContainer: ink,
        secondary: const Color(0xFF54694E),
        secondaryContainer: const Color(0xFFE3EBCF),
        surface: paper,
        onSurface: ink,
        onSurfaceVariant: muted,
        outline: const Color(0xFF798879),
        outlineVariant: edge,
      );
  final theme = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'DM Sans',
    scaffoldBackgroundColor: paper,
  );
  return theme.copyWith(
    textTheme: theme.textTheme.copyWith(
      headlineLarge: const TextStyle(
        fontFamily: 'DM Serif Text',
        color: ink,
        fontSize: 38,
        height: 1.12,
      ),
      headlineMedium: const TextStyle(
        fontFamily: 'DM Serif Text',
        color: ink,
        fontSize: 31,
        height: 1.16,
      ),
      headlineSmall: const TextStyle(
        fontFamily: 'DM Serif Text',
        color: ink,
        fontSize: 24,
        height: 1.20,
      ),
      titleLarge: const TextStyle(
        fontFamily: 'DM Serif Text',
        color: ink,
        fontSize: 23,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'DM Serif Text',
        color: ink,
        fontSize: 24,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: edge),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: edge),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: paper,
      indicatorColor: Color(0xFFDFE9D8),
      height: 68,
      surfaceTintColor: Colors.transparent,
    ),
    dividerColor: edge,
    dividerTheme: const DividerThemeData(color: edge, space: 1),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
