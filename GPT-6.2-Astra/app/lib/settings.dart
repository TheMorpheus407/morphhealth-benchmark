import 'package:flutter/material.dart';
import 'entries.dart';
import 'shared.dart';
import 'transfer.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, this.areasOnly = false});
  final bool areasOnly;
  @override
  Widget build(BuildContext context) {
    final m = AppModel.of(context), t = m.t;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          areasOnly
              ? t('Meine Bereiche', 'My areas')
              : t('Einstellungen', 'Settings'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
        children: [
          if (!areasOnly) ...[
            Text(
              t('Darstellung', 'Appearance'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 3,
                ),
                child: DropdownButtonFormField<String>(
                  key: ValueKey(m.en),
                  initialValue: m.en ? 'en' : 'de',
                  decoration: InputDecoration(
                    labelText: t('Sprache', 'Language'),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'de', child: Text('Deutsch')),
                    DropdownMenuItem(value: 'en', child: Text('English')),
                  ],
                  onChanged: (v) {
                    if (v != null) updatePreferences(context, {'language': v});
                  },
                ),
              ),
            ),
            const SizedBox(height: 17),
          ],
          Text(
            t('In der Übersicht', 'On the overview'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (final a in Area.values)
                  SwitchListTile(
                    secondary: IconTile(a, size: 36),
                    title: Text(a.label(m)),
                    value: a.visible(m),
                    onChanged: (v) => updatePreferences(context, {
                      'visible': {a.name: v},
                    }),
                  ),
              ],
            ),
          ),
          if (!areasOnly) ...[
            const SizedBox(height: 17),
            Text(
              t('Online-Lebensmittelsuche', 'Online food search'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Card(
              child: SwitchListTile(
                title: const Text('Open Food Facts'),
                subtitle: Text(
                  t(
                    'Sendet Suchbegriffe und Barcodes bei einer Anfrage.',
                    'Sends search terms and barcodes when you request a product.',
                  ),
                ),
                value: m.settings['online'] == true,
                onChanged: (v) => updatePreferences(context, {'online': v}),
              ),
            ),
            const SizedBox(height: 17),
            Text(
              t('Daten verwalten', 'Manage data'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const Card(child: DataTools()),
          ],
        ],
      ),
    );
  }
}
