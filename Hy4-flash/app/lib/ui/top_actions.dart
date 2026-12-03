import 'package:flutter/material.dart';

import 'app_state.dart';
import 'history.dart';
import 'settings.dart';

class TopActions extends StatelessWidget {
  final AppState state;
  const TopActions({super.key, required this.state});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: state.l10n.t('navHistory'),
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => HistoryScreen(state: state),
              ),
            ),
          ),
          IconButton(
            tooltip: state.l10n.t('navSettings'),
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SettingsScreen(state: state),
              ),
            ),
          ),
        ],
      );
}
