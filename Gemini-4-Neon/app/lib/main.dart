import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'state/app_controller.dart';
import 'theme/app_theme.dart';
import 'ui/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MorphHealthBootstrap());
}

class MorphHealthBootstrap extends StatefulWidget {
  const MorphHealthBootstrap({super.key, this.preloadedController});

  final AppController? preloadedController;

  @override
  State<MorphHealthBootstrap> createState() => _MorphHealthBootstrapState();
}

class _MorphHealthBootstrapState extends State<MorphHealthBootstrap> {
  AppController? _controller;
  Object? _error;

  @override
  void initState() {
    super.initState();
    if (widget.preloadedController != null) {
      _controller = widget.preloadedController;
    } else {
      _init();
    }
  }

  Future<void> _init() async {
    try {
      final ctrl = await AppController.bootstrap();
      if (mounted) {
        setState(() => _controller = ctrl);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    if (ctrl == null) {
      return MaterialApp(
        title: 'MorphHealth',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: Scaffold(
          body: Center(
            child: _error != null
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.lock_outline, size: 40),
                        const SizedBox(height: 12),
                        Text(
                          'Startfehler / Startup error:\n$_error',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () {
                            setState(() => _error = null);
                            _init();
                          },
                          child: const Text('Erneut versuchen / Retry'),
                        ),
                      ],
                    ),
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    }

    return MorphHealthApp(controller: ctrl);
  }
}

class MorphHealthApp extends StatelessWidget {
  const MorphHealthApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'MorphHealth',
          debugShowCheckedModeBanner: false,
          locale: controller.locale,
          supportedLocales: const [Locale('de'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: controller.themeMode,
          home: HomeShell(controller: controller),
        );
      },
    );
  }
}
