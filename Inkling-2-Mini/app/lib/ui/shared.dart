import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/app_store.dart';
import '../core/app_config.dart';
import '../core/l10n_ext.dart';

/// Hält die AppStore-Entity und macht sie über den BuildContext verfügbar.
class StoreProvider extends InheritedWidget {
  final AppStore store;

  const StoreProvider({super.key, required this.store, required super.child});

  static AppStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreProvider>()!.store;

  @override
  bool updateShouldNotify(StoreProvider old) => old.store != store;
}

extension StoreAccess on BuildContext {
  AppStore get store => StoreProvider.of(this);
}

/// Kleiner Snackbar-Helfer.
void showSnack(BuildContext context, String message, {Duration duration = const Duration(seconds: 2)}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(SnackBar(
    content: Text(message),
    duration: duration,
  ));
}

/// Schiebt einen Bildschirm hin.
Future<T?> pushScreen<T>(BuildContext context, Widget screen) {
  return Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
}

/// Bestätigen-Dialog (statt Bottom-Sheet).
Future<bool> confirmDialog(BuildContext context, {required String title, required String message, String? confirmLabel, bool destructive = false}) async {
  final l10n = context.l10n;
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: destructive ? Icon(Icons.warning_amber_rounded, color: Theme.of(ctx).colorScheme.error) : null,
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.t('common.cancel'))),
        FilledButton(
          style: destructive ? FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error, foregroundColor: Theme.of(ctx).colorScheme.onError) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel ?? l10n.t('common.ok')),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Formatiert ein Gewicht (kg intern) als String mit Einheit aus settings.
String formatWeight(double kg, String displayUnit) {
  if (displayUnit == 'lb') {
    final lb = kg * 2.20462;
    return '${lb.toStringAsFixed(1)} lb';
  }
  return '${kg.toStringAsFixed(1)} kg';
}

double kgToDisplay(double kg, String displayUnit) => displayUnit == 'lb' ? kg * 2.20462 : kg;

double displayToKg(double value, String displayUnit) => displayUnit == 'lb' ? value / 2.20462 : value;

String formatIsoDay(String date, {String locale = 'de'}) {
  final d = DateTime.parse(date);
  final format = DateFormat('EEE, d. MMM y', locale.startsWith('de') ? 'de' : 'en');
  return format.format(d);
}
