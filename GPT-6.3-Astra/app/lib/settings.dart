import 'food_ui.dart';
import 'ui.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});
  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  bool busy = false;
  Future<void> transfer({
    required bool writing,
    required bool encrypted,
  }) async {
    if (busy) return;
    final j = Journal.of(context);
    final t = j.t;
    String? pass;
    if (encrypted) {
      pass = await showDialog<String>(
        context: context,
        builder: (_) => _Passphrase(writing),
      );
      if (pass == null || !mounted) return;
    } else if (writing) {
      if (!await confirm(
        context,
        t('Unverschlüsselte Kopie', 'Unencrypted copy'),
        t(
          'Die JSON-Datei enthält alle Gesundheitsdaten und Einstellungen im Klartext. Wähle einen privaten Speicherort und lösche unnötige Kopien.',
          'The JSON file includes all health data and settings in plain text. Choose a private location and delete unnecessary copies.',
        ),
        action: t('JSON exportieren', 'Export JSON'),
      )) {
        return;
      }
      if (!mounted) return;
    }
    setState(() => busy = true);
    try {
      if (writing) {
        final ok = await j.storage!.export(j.document, pass);
        if (ok && mounted) {
          toast(context, t('Datei gespeichert.', 'File saved.'));
        }
      } else {
        final doc = await j.storage!.read(pass);
        if (doc == null || !mounted) return;
        final n = doc['entries'].length;
        final f = doc['foods'].length;
        final online = doc['settings']['online'] as bool;
        setState(() => busy = false);
        final yes = await confirm(
          context,
          t('Alle lokalen Daten ersetzen?', 'Replace all local data?'),
          t(
            'Die Datei enthält $n Einträge und $f Lebensmittel. Alle bisherigen Daten und Einstellungen gehen verloren. Die Online-Suche ist danach ${online ? "aktiviert" : "deaktiviert"}.',
            'The file contains $n entries and $f foods. All current data and settings will be lost. Online search will be ${online ? "enabled" : "disabled"}.',
          ),
          danger: true,
          action: t('Ersetzen', 'Replace'),
        );
        if (!yes || !mounted) return;
        setState(() => busy = true);
        if (await j.replace(doc) && mounted) {
          toast(context, j.t('Daten übernommen.', 'Data imported.'));
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      }
    } on FormatException {
      if (mounted) {
        toast(
          context,
          t(
            'Ungültiges Datenformat. Nichts wurde geändert.',
            'Invalid data format. No data was changed.',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        toast(
          context,
          writing
              ? t('Speichern fehlgeschlagen.', 'Could not save file.')
              : encrypted
              ? t(
                  'Passphrase falsch oder Sicherung nicht lesbar.',
                  'Wrong passphrase or unreadable backup.',
                )
              : t(
                  'Datei nicht lesbar oder zu groß.',
                  'File unreadable or too large.',
                ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> erase() async {
    final j = Journal.of(context);
    final t = j.t;
    if (await confirm(
          context,
          t('Alle Daten endgültig löschen?', 'Permanently erase everything?'),
          t(
            'Alle Einträge, Lebensmittel und Einstellungen auf diesem Gerät werden gelöscht. Exportierte Dateien bleiben bestehen.',
            'All entries, foods and settings on this device will be deleted. Exported files remain.',
          ),
          action: t('Alles löschen', 'Erase all'),
          danger: true,
        ) &&
        mounted) {
      setState(() => busy = true);
      if (await j.erase() && mounted) {
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final t = j.t;
    final s = j.settings;
    Widget option(String key, Map<String, String> labels) =>
        SegmentedButton<String>(
          segments: [
            for (final v in labels.entries)
              ButtonSegment(value: v.key, label: Text(v.value)),
          ],
          selected: {s[key]},
          onSelectionChanged: (v) => j.configure({key: v.first}),
        );
    Widget tile(
      IconData icon,
      String name,
      VoidCallback action, {
      bool danger = false,
    }) => ListTile(
      leading: Icon(icon, color: danger ? rose : teal),
      title: Text(
        name,
        style: TextStyle(
          color: danger ? rose : ink,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: action,
      trailing: const Icon(Icons.chevron_right, size: 19),
    );
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(t('Einstellungen', 'Settings'))),
        body: Stack(
          children: [
            AbsorbPointer(
              absorbing: busy,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                children: [
                  SectionTitle(t('Sprache', 'Language')),
                  option('language', {'de': 'Deutsch', 'en': 'English'}),
                  SectionTitle(t('Übersicht', 'Overview')),
                  Panel(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final area in areas)
                          SwitchListTile(
                            secondary: Icon(
                              areaIcons[area],
                              color: areaColors[area],
                            ),
                            title: Text(areaName(area, j.en)),
                            value: j.visible(area),
                            onChanged: (v) => j.setVisible(area, v),
                          ),
                      ],
                    ),
                  ),
                  SectionTitle(t('Gewichtseinheit', 'Weight unit')),
                  option('unit', {'kg': 'kg', 'lb': 'lb'}),
                  SectionTitle(t('Tagebuch', 'Diary')),
                  Panel(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        tile(
                          Icons.flag_outlined,
                          t('Tagesziele', 'Daily goals'),
                          () => editGoals(context),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: Text(t('Zyklusschätzung', 'Cycle estimate')),
                          subtitle: Text(
                            t(
                              'Ausschalten, um nur das Tagebuch zu verwenden.',
                              'Turn off to use the diary without estimates.',
                            ),
                          ),
                          value: s['forecast'],
                          onChanged: (v) => j.configure({'forecast': v}),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: Text(
                            t(
                              'Open Food Facts durchsuchen',
                              'Search Open Food Facts',
                            ),
                          ),
                          subtitle: Text(
                            t(
                              'Nur bei einer Suche werden Name oder Barcode an $foodBase gesendet. Daten von Open Food Facts (ODbL).',
                              'Only a search sends a food name or barcode to $foodBase. Data by Open Food Facts (ODbL).',
                            ),
                          ),
                          value: s['online'],
                          onChanged: (v) => j.configure({'online': v}),
                        ),
                      ],
                    ),
                  ),
                  SectionTitle(t('Daten & Privatsphäre', 'Data & privacy')),
                  Text(
                    t(
                      'Deine Daten sind auf diesem Gerät verschlüsselt. Bewahre Sicherung und Passphrase getrennt auf.',
                      'Your data is encrypted on this device. Keep your backup and passphrase separate.',
                    ),
                    style: const TextStyle(color: muted),
                  ),
                  const SizedBox(height: 12),
                  Panel(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        tile(
                          Icons.enhanced_encryption_outlined,
                          t('Sicherung erstellen', 'Create backup'),
                          () => transfer(writing: true, encrypted: true),
                        ),
                        tile(
                          Icons.restore,
                          t('Sicherung wiederherstellen', 'Restore backup'),
                          () => transfer(writing: false, encrypted: true),
                        ),
                        const Divider(height: 1),
                        tile(
                          Icons.file_upload_outlined,
                          t('JSON exportieren', 'Export JSON'),
                          () => transfer(writing: true, encrypted: false),
                        ),
                        tile(
                          Icons.file_download_outlined,
                          t('JSON importieren', 'Import JSON'),
                          () => transfer(writing: false, encrypted: false),
                        ),
                        const Divider(height: 1),
                        tile(
                          Icons.delete_forever_outlined,
                          t('Alle Daten löschen', 'Erase all data'),
                          erase,
                          danger: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Center(
                    child: Text(
                      'MorphHealth   ·   1.0-rc3',
                      style: TextStyle(color: muted),
                    ),
                  ),
                ],
              ),
            ),
            if (busy)
              const Positioned.fill(
                child: ColoredBox(
                  color: Color(0x66ffffff),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Passphrase extends StatefulWidget {
  final bool writing;
  const _Passphrase(this.writing);
  @override
  State<_Passphrase> createState() => _PassphraseState();
}

class _PassphraseState extends State<_Passphrase> {
  final pass = TextEditingController();
  final again = TextEditingController();
  String? error;
  bool obscure = true;
  @override
  void dispose() {
    pass.dispose();
    again.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Journal.of(context).t;
    Widget field(TextEditingController c, String label) => TextField(
      controller: c,
      obscureText: obscure,
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      maxLength: 1024,
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
        suffixIcon: c != pass
            ? null
            : IconButton(
                tooltip: obscure
                    ? t('Anzeigen', 'Show')
                    : t('Verbergen', 'Hide'),
                onPressed: () => setState(() => obscure = !obscure),
                icon: Icon(
                  obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
      ),
    );
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.writing
            ? t('Passphrase festlegen', 'Set passphrase')
            : t('Sicherung öffnen', 'Open backup'),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.writing)
            Text(
              t(
                'Mindestens 10 Zeichen. Ohne die Passphrase lässt sich die Sicherung nicht öffnen.',
                'At least 10 characters. You need the passphrase to open your backup.',
              ),
            ),
          const SizedBox(height: 14),
          field(pass, 'Passphrase'),
          if (widget.writing) ...[
            const SizedBox(height: 12),
            field(again, t('Wiederholen', 'Repeat')),
          ],
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t('Abbrechen', 'Cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (pass.text.trim().characters.length < 10 ||
                pass.text.length > 1024) {
              setState(
                () => error = t(
                  '10 bis 1024 Zeichen verwenden.',
                  'Use 10 to 1024 characters.',
                ),
              );
            } else if (widget.writing && pass.text != again.text) {
              setState(
                () => error = t(
                  'Passphrasen stimmen nicht überein.',
                  'Passphrases do not match.',
                ),
              );
            } else {
              Navigator.pop(context, pass.text);
            }
          },
          child: Text(t('Weiter', 'Continue')),
        ),
      ],
    );
  }
}
