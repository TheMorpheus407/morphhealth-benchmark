import 'package:flutter/material.dart';

import '../core/l10n_ext.dart';
import 'shared.dart';
import 'widgets.dart';
import '../shared/models.dart';
import 'history_screen.dart';
import 'settings_screen.dart';
import 'symptom_screen.dart';

class SymptomsScreen extends StatefulWidget {
  const SymptomsScreen({super.key});

  @override
  State<SymptomsScreen> createState() => _SymptomsScreenState();
}

class _SymptomsScreenState extends State<SymptomsScreen> {
  String _selectedSymptom = 'all';

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final data = store.data;
    final l10n = context.l10n;
    final names = data.symptoms.map((s) => s.name).toSet().toList()..sort();
    final filtered = _selectedSymptom == 'all'
        ? data.symptoms
        : data.symptoms.where((s) => s.name == _selectedSymptom).toList();
    final sorted = [...filtered]..sort((a, b) => (b.date + (b.time ?? '')).compareTo(a.date + (a.time ?? '')));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('symptoms.title')),
        actions: [
          IconButton(icon: const Icon(Icons.search), tooltip: l10n.t('nav.history'), onPressed: () => pushScreen(context, const HistoryScreen())),
          IconButton(icon: const Icon(Icons.settings_outlined), tooltip: l10n.t('nav.settings'), onPressed: () => pushScreen(context, const SettingsScreen())),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'symptom-add',
        icon: const Icon(Icons.add),
        label: Text(l10n.t('symptoms.addSymptom')),
        onPressed: () => _addSymptom(context),
      ),
      body: Column(
        children: [
          // Filterleiste
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: [
                _filterChip(l10n.t('symptoms.all'), 'all'),
                ...names.map((n) => _filterChip(n, n)),
              ],
            ),
          ),
          Expanded(
            child: sorted.isEmpty
                ? EmptyState(
                    icon: Icons.self_improvement_outlined,
                    title: l10n.t('symptoms.empty'),
                    subtitle: l10n.t('symptoms.emptyHint'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
                    itemCount: sorted.length,
                    itemBuilder: (context, i) => _symptomTile(context, sorted[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String value) {
    final selected = _selectedSymptom == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _selectedSymptom = value),
      ),
    );
  }

  Widget _symptomTile(BuildContext context, SymptomEntry s) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Card(
        child: ListTile(
          dense: true,
          leading: _intensityDot(s.intensity),
          title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('${s.date}${s.time != null ? ' · ' + s.time! : ''}${s.note != null && s.note!.isNotEmpty ? ' · ' + s.note! : ''}'),
          trailing: Text('${s.intensity}/10', style: const TextStyle(fontWeight: FontWeight.w700)),
          onTap: () => _editSymptom(context, s),
        ),
      ),
    );
  }

  Widget _intensityDot(int intensity) {
    final color = intensity < 4
        ? const Color(0xFF71A288)
        : intensity < 7
            ? const Color(0xFFD0A340)
            : const Color(0xFFC2593D);
    return CircleAvatar(
      radius: 12,
      backgroundColor: color.withValues(alpha: 0.18),
      child: Text('$intensity', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: color)),
    );
  }

  Future<void> _addSymptom(BuildContext context) async {
    await pushScreen(context, const SymptomScreen());
    setState(() {});
  }

  Future<void> _editSymptom(BuildContext context, SymptomEntry s) async {
    await pushScreen(context, SymptomScreen(entry: s));
    setState(() {});
  }
}
