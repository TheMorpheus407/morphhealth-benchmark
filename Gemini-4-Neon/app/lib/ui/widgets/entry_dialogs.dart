import 'package:flutter/material.dart';

import '../../core/models/hydration_entry.dart';
import '../../core/models/id_generator.dart';
import '../../core/models/local_date.dart';
import '../../core/models/period_record.dart';
import '../../core/models/symptom_entry.dart';
import '../../core/models/weight_entry.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';

/// Shared clean bottom sheets and dialogs for recurring health entries so they
/// can be triggered consistently from Overview, Day Detail, Module Tabs, and History.
class EntryDialogs {
  static Future<bool> confirmDelete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteConfirmTitle),
        content: Text(l10n.deleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    return result == true;
  }

  static Future<void> showWaterSheet(
    BuildContext context,
    AppController controller, {
    LocalDate? date,
    WaterEntry? existing,
  }) async {
    final l10n = AppLocalizations.of(context);
    final amountCtrl = TextEditingController(
      text: existing != null ? '${existing.amountMl}' : '250',
    );
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    var targetDate = existing?.localDate ?? date ?? controller.selectedDate;
    String? errorText;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom +
                MediaQuery.viewPaddingOf(ctx).bottom +
                20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? l10n.addWater : '${l10n.water} · ${l10n.edit}',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final ml in const [150, 200, 250, 330, 500, 750])
                      ActionChip(
                        label: Text('$ml ml'),
                        onPressed: () => setState(() {
                          amountCtrl.text = '$ml';
                          errorText = null;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: '${l10n.amount} (ml)',
                    errorText: errorText,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: InputDecoration(
                    labelText: '${l10n.note} (${l10n.optional})',
                  ),
                ),
                const SizedBox(height: 12),
                _DateRowButton(
                  label: l10n.date,
                  date: targetDate,
                  onPick: (d) => setState(() => targetDate = d),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (existing != null) ...[
                      OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await confirmDelete(ctx);
                          if (ok) {
                            await controller.deleteWater(existing.id);
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        },
                        icon: const Icon(Icons.delete_outline),
                        label: Text(l10n.delete),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          final ml = int.tryParse(amountCtrl.text.trim());
                          if (ml == null || ml <= 0 || ml > 10000) {
                            setState(() {
                              errorText = l10n.t(
                                'Bitte eine gültige Menge in ml eingeben.',
                                'Please enter a valid amount in ml.',
                              );
                            });
                            return;
                          }
                          final note = noteCtrl.text.trim();
                          if (existing != null) {
                            await controller.saveWater(
                              existing.copyWith(
                                amountMl: ml,
                                localDate: targetDate,
                                note: note.isEmpty ? null : note,
                                clearNote: note.isEmpty,
                              ),
                            );
                          } else {
                            await controller.addWater(
                              ml,
                              date: targetDate,
                              note: note.isEmpty ? null : note,
                            );
                          }
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: Text(l10n.save),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Future<void> showCaffeineSheet(
    BuildContext context,
    AppController controller, {
    LocalDate? date,
    CaffeineEntry? existing,
  }) async {
    final l10n = AppLocalizations.of(context);
    final amountCtrl = TextEditingController(
      text: existing != null
          ? l10n.formatNumber(existing.amountMg, decimals: 0)
          : '80',
    );
    final labelCtrl = TextEditingController(text: existing?.label ?? '');
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    var targetDate = existing?.localDate ?? date ?? controller.selectedDate;
    String? errorText;

    final presets = [
      (l10n.t('Espresso', 'Espresso'), 60),
      (l10n.t('Filterkaffee', 'Filter coffee'), 90),
      (l10n.t('Schwarzer Tee', 'Black tea'), 45),
      (l10n.t('Grüner Tee', 'Green tea'), 30),
      (l10n.t('Matcha', 'Matcha'), 70),
    ];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom +
                MediaQuery.viewPaddingOf(ctx).bottom +
                20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null
                      ? l10n.addCaffeine
                      : '${l10n.caffeine} · ${l10n.edit}',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final preset in presets)
                      ActionChip(
                        label: Text('${preset.$1} (${preset.$2} mg)'),
                        onPressed: () => setState(() {
                          amountCtrl.text = '${preset.$2}';
                          labelCtrl.text = preset.$1;
                          errorText = null;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: '${l10n.caffeine} (mg)',
                    errorText: errorText,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: labelCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.caffeineSourceLabel,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: InputDecoration(
                    labelText: '${l10n.note} (${l10n.optional})',
                  ),
                ),
                const SizedBox(height: 12),
                _DateRowButton(
                  label: l10n.date,
                  date: targetDate,
                  onPick: (d) => setState(() => targetDate = d),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (existing != null) ...[
                      OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await confirmDelete(ctx);
                          if (ok) {
                            await controller.deleteCaffeine(existing.id);
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        },
                        icon: const Icon(Icons.delete_outline),
                        label: Text(l10n.delete),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          final mg = double.tryParse(
                            amountCtrl.text.trim().replaceAll(',', '.'),
                          );
                          if (mg == null || mg <= 0 || mg > 5000) {
                            setState(() {
                              errorText = l10n.t(
                                'Bitte eine gültige Koffeinmenge in mg eingeben.',
                                'Please enter a valid caffeine amount in mg.',
                              );
                            });
                            return;
                          }
                          final label = labelCtrl.text.trim();
                          final note = noteCtrl.text.trim();
                          if (existing != null) {
                            await controller.saveCaffeine(
                              existing.copyWith(
                                amountMg: mg,
                                localDate: targetDate,
                                label: label.isEmpty ? null : label,
                                clearLabel: label.isEmpty,
                                note: note.isEmpty ? null : note,
                                clearNote: note.isEmpty,
                              ),
                            );
                          } else {
                            await controller.addCaffeine(
                              mg,
                              date: targetDate,
                              label: label.isEmpty ? null : label,
                              note: note.isEmpty ? null : note,
                            );
                          }
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: Text(l10n.save),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Future<void> showWeightSheet(
    BuildContext context,
    AppController controller, {
    LocalDate? date,
    WeightEntry? existing,
  }) async {
    final l10n = AppLocalizations.of(context);
    var unit = controller.preferences.weightUnit;
    var targetDate = existing?.date ?? date ?? controller.selectedDate;
    final initialVal = existing != null
        ? existing.valueIn(unit).toStringAsFixed(1)
        : '';
    final valueCtrl = TextEditingController(
      text: l10n.isDe ? initialVal.replaceAll('.', ',') : initialVal,
    );
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    String? errorText;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom +
                MediaQuery.viewPaddingOf(ctx).bottom +
                20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? l10n.addWeight : l10n.editWeight,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: valueCtrl,
                        autofocus: existing == null,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: '${l10n.weight} (${unit.jsonValue})',
                          errorText: errorText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SegmentedButton<WeightUnit>(
                      segments: const [
                        ButtonSegment(value: WeightUnit.kg, label: Text('kg')),
                        ButtonSegment(value: WeightUnit.lb, label: Text('lb')),
                      ],
                      selected: {unit},
                      onSelectionChanged: (sel) {
                        final next = sel.first;
                        if (next == unit) return;
                        final parsed = double.tryParse(
                          valueCtrl.text.trim().replaceAll(',', '.'),
                        );
                        setState(() {
                          if (parsed != null && parsed > 0) {
                            final kg = unit.toKg(parsed);
                            final converted = next.fromKg(kg).toStringAsFixed(1);
                            valueCtrl.text = l10n.isDe
                                ? converted.replaceAll('.', ',')
                                : converted;
                          }
                          unit = next;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: InputDecoration(
                    labelText: '${l10n.note} (${l10n.optional})',
                  ),
                ),
                const SizedBox(height: 12),
                _DateRowButton(
                  label: l10n.date,
                  date: targetDate,
                  onPick: (d) => setState(() => targetDate = d),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (existing != null) ...[
                      OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await confirmDelete(ctx);
                          if (ok) {
                            await controller.deleteWeight(existing.id);
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        },
                        icon: const Icon(Icons.delete_outline),
                        label: Text(l10n.delete),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          final raw = double.tryParse(
                            valueCtrl.text.trim().replaceAll(',', '.'),
                          );
                          if (raw == null || raw <= 0) {
                            setState(() {
                              errorText = l10n.t(
                                'Bitte ein gültiges Gewicht eingeben.',
                                'Please enter a valid weight.',
                              );
                            });
                            return;
                          }
                          final kg = unit.toKg(raw);
                          if (kg <= 1 || kg > 600) {
                            setState(() {
                              errorText = l10n.t(
                                'Gewicht außerhalb des gültigen Bereichs.',
                                'Weight out of valid range.',
                              );
                            });
                            return;
                          }
                          final note = noteCtrl.text.trim();
                          final entry = WeightEntry(
                            id: existing?.id ?? IdGenerator.nextId('weight'),
                            date: targetDate,
                            weightKg: kg,
                            note: note.isEmpty ? null : note,
                          );
                          await controller.saveWeight(entry);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: Text(l10n.save),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Future<void> showSymptomSheet(
    BuildContext context,
    AppController controller, {
    LocalDate? date,
    SymptomEntry? existing,
    String? initialName,
  }) async {
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController(
      text: existing?.name ?? initialName ?? '',
    );
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    var intensity = existing?.intensity ?? 4;
    var targetDate = existing?.localDate ?? date ?? controller.selectedDate;
    final nowDt = controller.clock.now();
    var selectedTime = TimeOfDay(hour: nowDt.hour, minute: nowDt.minute);
    if (existing != null) {
      final parsed = DateTime.tryParse(existing.timestamp)?.toLocal();
      if (parsed != null) {
        selectedTime = TimeOfDay(hour: parsed.hour, minute: parsed.minute);
      }
    }
    final recentNames = controller.repository.distinctSymptomNames.take(10).toList();
    String? errorText;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom +
                MediaQuery.viewPaddingOf(ctx).bottom +
                20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? l10n.addSymptom : l10n.editSymptom,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.symptomName,
                    hintText: l10n.symptomNameHint,
                    errorText: errorText,
                  ),
                ),
                if (recentNames.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final s in recentNames)
                        ActionChip(
                          label: Text(s),
                          onPressed: () => setState(() {
                            nameCtrl.text = s;
                            errorText = null;
                          }),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      l10n.intensity,
                      style: Theme.of(ctx).textTheme.titleSmall,
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(ctx)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$intensity / 10',
                        style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: Theme.of(ctx).colorScheme.primary,
                            ),
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: intensity.toDouble(),
                  min: 0,
                  max: 10,
                  divisions: 10,
                  label: '$intensity',
                  onChanged: (v) => setState(() => intensity = v.round()),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '0 · ${l10n.t('keine / minimal', 'none / minimal')}',
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                    Text(
                      '10 · ${l10n.t('sehr stark', 'very strong')}',
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: '${l10n.note} (${l10n.optional})',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _DateRowButton(
                        label: l10n.date,
                        date: targetDate,
                        onPick: (d) => setState(() => targetDate = d),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: ctx,
                          initialTime: selectedTime,
                        );
                        if (picked != null) {
                          setState(() => selectedTime = picked);
                        }
                      },
                      icon: const Icon(Icons.schedule, size: 18),
                      label: Text(
                        '${selectedTime.hour.toString().padLeft(2, '0')}:'
                        '${selectedTime.minute.toString().padLeft(2, '0')}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (existing != null) ...[
                      OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await confirmDelete(ctx);
                          if (ok) {
                            await controller.deleteSymptom(existing.id);
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        },
                        icon: const Icon(Icons.delete_outline),
                        label: Text(l10n.delete),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          final name = nameCtrl.text.trim();
                          if (name.isEmpty) {
                            setState(() {
                              errorText = l10n.t(
                                'Bitte einen Symptomnamen eingeben.',
                                'Please enter a symptom name.',
                              );
                            });
                            return;
                          }
                          final ts = DateTime(
                            targetDate.year,
                            targetDate.month,
                            targetDate.day,
                            selectedTime.hour,
                            selectedTime.minute,
                          ).toUtc().toIso8601String();
                          final note = noteCtrl.text.trim();
                          final entry = SymptomEntry(
                            id: existing?.id ?? IdGenerator.nextId('symptom'),
                            name: name,
                            intensity: intensity,
                            localDate: targetDate,
                            timestamp: ts,
                            note: note.isEmpty ? null : note,
                          );
                          await controller.saveSymptom(entry);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: Text(l10n.save),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Future<void> showPeriodSpanSheet(
    BuildContext context,
    AppController controller, {
    LocalDate? initialStart,
    PeriodRecord? existing,
  }) async {
    final l10n = AppLocalizations.of(context);
    var startDate = existing?.startDate ?? initialStart ?? controller.selectedDate;
    LocalDate? endDate = existing?.endDate;
    var isOngoing = existing != null ? existing.endDate == null : false;
    if (existing == null) {
      endDate = startDate.addDays(4);
    }
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    String? errorText;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom +
                MediaQuery.viewPaddingOf(ctx).bottom +
                20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? l10n.logPeriod : l10n.editPeriod,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 12),
                _DateRowButton(
                  label: l10n.periodStart,
                  date: startDate,
                  onPick: (d) => setState(() {
                    startDate = d;
                    if (endDate != null && endDate!.isBefore(startDate)) {
                      endDate = startDate.addDays(4);
                    }
                    errorText = null;
                  }),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.ongoing),
                  value: isOngoing,
                  onChanged: (v) => setState(() {
                    isOngoing = v;
                    if (!v && endDate == null) {
                      endDate = startDate.addDays(4);
                    }
                    errorText = null;
                  }),
                ),
                if (!isOngoing) ...[
                  _DateRowButton(
                    label: l10n.periodEnd,
                    date: endDate ?? startDate,
                    onPick: (d) => setState(() {
                      endDate = d;
                      errorText = null;
                    }),
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: '${l10n.note} (${l10n.optional})',
                  ),
                ),
                if (errorText != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    errorText!,
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (existing != null) ...[
                      OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await confirmDelete(ctx);
                          if (ok) {
                            await controller.deletePeriod(existing.id);
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        },
                        icon: const Icon(Icons.delete_outline),
                        label: Text(l10n.delete),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          final effectiveEnd = isOngoing ? null : endDate;
                          final err = controller.cycleService.validatePeriodSpan(
                            startDate: startDate,
                            endDate: effectiveEnd,
                            editingId: existing?.id,
                            languageCode: l10n.languageCode,
                          );
                          if (err != null) {
                            setState(() => errorText = err);
                            return;
                          }
                          final note = noteCtrl.text.trim();
                          final rec = PeriodRecord(
                            id: existing?.id ?? IdGenerator.nextId('period'),
                            startDate: startDate,
                            endDate: effectiveEnd,
                            note: note.isEmpty ? null : note,
                          );
                          await controller.savePeriod(rec);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: Text(l10n.save),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Future<void> showPeriodDayLogSheet(
    BuildContext context,
    AppController controller, {
    required LocalDate date,
  }) async {
    final l10n = AppLocalizations.of(context);
    final existing = controller.repository.periodDayLogForDate(date);
    var flow = existing?.flow ?? FlowIntensity.none;
    final noteCtrl = TextEditingController(text: existing?.note ?? '');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom +
                MediaQuery.viewPaddingOf(ctx).bottom +
                20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${l10n.bleedingStrength} · ${l10n.formatDate(date)}',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in FlowIntensity.values)
                      ChoiceChip(
                        label: Text(l10n.flowName(f)),
                        selected: flow == f,
                        onSelected: (_) => setState(() => flow = f),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: '${l10n.note} (${l10n.optional})',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    final note = noteCtrl.text.trim();
                    await controller.savePeriodDayLog(
                      PeriodDayLog(
                        date: date,
                        flow: flow,
                        note: note.isEmpty ? null : note,
                      ),
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: Text(l10n.save),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DateRowButton extends StatelessWidget {
  const _DateRowButton({
    required this.label,
    required this.date,
    required this.onPick,
  });

  final String label;
  final LocalDate date;
  final ValueChanged<LocalDate> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OutlinedButton.icon(
      onPressed: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date.toLocalDateTime(),
          firstDate: DateTime(1990),
          lastDate: DateTime(date.year + 2, 12, 31),
        );
        if (picked != null) {
          onPick(LocalDate.fromDateTime(picked));
        }
      },
      icon: const Icon(Icons.calendar_today_outlined, size: 18),
      label: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            l10n.formatDate(date),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
