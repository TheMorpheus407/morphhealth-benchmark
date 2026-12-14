import 'package:flutter/material.dart';

import '../core/l10n_ext.dart';
import '../core/date_utils.dart';
import 'shared.dart';
import 'widgets.dart';
import '../shared/models.dart';
import 'weight_form_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class WeightScreen extends StatefulWidget {
  const WeightScreen({super.key});

  @override
  State<WeightScreen> createState() => _WeightScreenState();
}

class _WeightScreenState extends State<WeightScreen> {
  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final data = store.data;
    final l10n = context.l10n;
    final sorted = [...data.weightEntries]..sort((a, b) => b.date.compareTo(a.date));
    final current = sorted.isEmpty ? null : sorted.first;
    final previous = sorted.length > 1 ? sorted[1] : null;
    final change = current != null && previous != null ? current.kg - previous.kg : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('weight.title')),
        actions: [
          IconButton(icon: const Icon(Icons.search), tooltip: l10n.t('nav.history'), onPressed: () => pushScreen(context, const HistoryScreen())),
          IconButton(icon: const Icon(Icons.settings_outlined), tooltip: l10n.t('nav.settings'), onPressed: () => pushScreen(context, const SettingsScreen())),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'weight-add',
        icon: const Icon(Icons.add),
        label: Text(l10n.t('weight.addWeight')),
        onPressed: () => _addWeight(context),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 90, top: 8),
        children: [
          _currentWeightCard(context, current, change, previous, l10n),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(l10n.t('weight.history'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ),
          if (sorted.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: EmptyState(
                icon: Icons.monitor_weight_outlined,
                title: l10n.t('weight.empty'),
                subtitle: l10n.t('weight.emptyHint'),
              ),
            )
          else
            ...sorted.map((w) => _weightTile(context, w)),
        ],
      ),
    );
  }

  Widget _currentWeightCard(BuildContext context, WeightEntry? current, double? change, WeightEntry? previous, dynamic l10n) {
    final units = context.store.data.settings.weightUnit;
    final color = change == null
        ? Theme.of(context).colorScheme.onSurfaceVariant
        : (change > 0 ? Theme.of(context).colorScheme.error : Theme.of(context).colorScheme.primary);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.t('weight.current'), style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            current != null
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatWeight(current.kg, units),
                        style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700, color: Color(0xFF33675B)),
                      ),
                      if (change != null)
                        Text(
                          '${change > 0 ? '+' : ''}${units == 'lb' ? (change * 2.20462).toStringAsFixed(1) : change.toStringAsFixed(1)} ${units == 'lb' ? 'lb' : 'kg'}',
                          style: TextStyle(color: color, fontWeight: FontWeight.w600),
                        ),
                    ],
                  )
                : Text('—', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (current != null)
              Text('${current.date}${current.time != null ? ' · ' + current.time! : ''}', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            if (change != null && previous != null)
              Text('${l10n.t('weight.changeSinceLast')} · ${previous.date}', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _weightTile(BuildContext context, WeightEntry w) {
    final l10n = context.l10n;
    final units = context.store.data.settings.weightUnit;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Card(
        child: ListTile(
          dense: true,
          leading: Icon(Icons.monitor_weight_outlined, size: 20, color: Theme.of(context).colorScheme.primary),
          title: Text(formatWeight(w.kg, units), style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('${w.date}${w.time != null ? ' · ' + w.time! : ''}'),
          trailing: PopupMenuButton<String>(
            onSelected: (v) => v == 'edit' ? _editWeight(context, w) : _deleteWeight(context, w),
            itemBuilder: (ctx) => [
              PopupMenuItem(value: 'edit', child: Text(l10n.t('common.edit'))),
              PopupMenuItem(value: 'delete', child: Text(l10n.t('common.delete'), style: TextStyle(color: Theme.of(context).colorScheme.error))),
            ],
          ),
          onTap: () => _editWeight(context, w),
        ),
      ),
    );
  }

  Future<void> _addWeight(BuildContext context) async {
    await pushScreen(context, const WeightFormScreen());
    setState(() {});
  }

  Future<void> _editWeight(BuildContext context, WeightEntry w) async {
    await pushScreen(context, WeightFormScreen(entry: w));
    setState(() {});
  }

  Future<void> _deleteWeight(BuildContext context, WeightEntry w) async {
    final l10n = context.l10n;
    final ok = await confirmDialog(context, title: l10n.t('weight.deleteWeight'), message: '${l10n.t('common.delete')}: ${w.date}?', destructive: true);
    if (ok == true) {
      await context.store.deleteWeight(w.id);
      showSnack(context, l10n.t('toast.weightDeleted'));
    }
  }
}
