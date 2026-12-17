import 'package:flutter/material.dart';

import 'l10n/app_localizations.dart';
import 'platform/platform_bridge.dart';
import 'state/app_controller.dart';
import 'ui/errors.dart';
import 'ui/screens/app_shell.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MorphHealthApp());
}

/// Wurzel der Anwendung.
///
/// Öffnet den lokalen Datenbestand über die Plattformschicht und zeigt
/// anschließend die Anwendung in der eingestellten Sprache und Darstellung.
/// Schlägt das Öffnen fehl, erscheint ein Startbildschirm mit der
/// Möglichkeit, den Bestand zu verwerfen und neu zu beginnen.
class MorphHealthApp extends StatefulWidget {
  const MorphHealthApp({super.key, this.platform});

  /// Plattformzugriff; in Tests wird eine eigene Implementierung übergeben.
  final PlatformApi? platform;

  @override
  State<MorphHealthApp> createState() => _MorphHealthAppState();
}

class _MorphHealthAppState extends State<MorphHealthApp> {
  late Future<AppController> _future = _open();
  AppController? _controller;
  Object? _startError;
  bool _startingFresh = false;

  PlatformApi get _platform => widget.platform ?? MethodChannelPlatformApi();

  Future<AppController> _open() async {
    final controller = await AppController.open(platform: _platform);
    _controller = controller;
    return controller;
  }

  Future<void> _startFresh() async {
    setState(() => _startingFresh = true);
    try {
      await _platform.resetDataKey(deleteJournal: true);
      _startError = null;
      _future = _open();
    } catch (error) {
      _startError = error;
    } finally {
      if (mounted) setState(() => _startingFresh = false);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppController>(
      future: _future,
      builder: (context, snapshot) {
        final controller = snapshot.data;
        if (controller != null) {
          return ListenableBuilder(
            listenable: controller,
            builder: (context, _) => _application(controller),
          );
        }
        return _bootScreen(snapshot.error);
      },
    );
  }

  Widget _application(AppController controller) {
    final settings = controller.settings;
    return MaterialApp(
      title: 'MorphHealth',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: Locale(settings.locale),
      theme: MorphHealthTheme.light(),
      darkTheme: MorphHealthTheme.dark(),
      themeMode: MorphHealthTheme.modeFor(settings.theme),
      home: AppShell(controller: controller),
    );
  }

  /// Startbildschirm: Fortschritt oder Fehler mit Neustartmöglichkeit.
  Widget _bootScreen(Object? error) {
    return MaterialApp(
      title: 'MorphHealth',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('de'),
      theme: MorphHealthTheme.light(),
      darkTheme: MorphHealthTheme.dark(),
      home: _BootScreen(
        error: error,
        startError: _startError,
        busy: _startingFresh,
        onStartFresh: _startFresh,
      ),
    );
  }
}

class _BootScreen extends StatelessWidget {
  const _BootScreen({
    required this.error,
    required this.startError,
    required this.busy,
    required this.onStartFresh,
  });

  final Object? error;
  final Object? startError;
  final bool busy;
  final VoidCallback onStartFresh;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final failure = startError ?? error;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: failure == null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(l10n.bootOpening),
                  ],
                )
              : ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Icon(
                        Icons.error_outline,
                        size: 48,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.errorStartTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        describeError(context, failure),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.errorStartHint,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      ExpansionTile(
                        title: Text(
                          l10n.errorDetails,
                          style: theme.textTheme.labelLarge,
                        ),
                        children: <Widget>[
                          Align(
                            alignment: Alignment.centerLeft,
                            child: SelectableText(
                              errorDetails(failure),
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        icon: const Icon(Icons.delete_forever_outlined),
                        label: Text(l10n.errorStartFresh),
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.colorScheme.error,
                          foregroundColor: theme.colorScheme.onError,
                        ),
                        onPressed: busy
                            ? null
                            : () => _confirmStartFresh(context),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Future<void> _confirmStartFresh(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.errorStartFresh),
        content: Text(l10n.errorStartFreshConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonConfirm),
          ),
        ],
      ),
    );
    if (confirmed ?? false) onStartFresh();
  }
}
