import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/main.dart';
import 'package:morphhealth/ui/screens/app_shell.dart';

import 'support/test_harness.dart';

void main() {
  testWidgets('startet mit leerem Bestand und zeigt die Übersicht',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.text('Übersicht'), findsWidgets);
    expect(find.text('Eintrag erfassen'), findsOneWidget);
    expect(find.text('Wasser erfassen'), findsOneWidget);
    expect(find.text('Übersicht'), findsWidgets);
    expect(find.byTooltip('Historie'), findsOneWidget);
    expect(find.byTooltip('Verläufe'), findsOneWidget);
    expect(find.byTooltip('Einstellungen'), findsOneWidget);
    expect(controller.recoveryWarnings, isEmpty);
    expect(controller.settings.locale, 'de');
    expect(controller.app.recordCounts().containsKey('diary'), isFalse);
  });

  testWidgets('zeigt den Startbildschirm, wenn der Schlüssel fehlt',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path)
      ..failKey = true;
    await tester.pumpWidget(MorphHealthApp(platform: platform));
    await settle(tester);

    expect(find.text('MorphHealth konnte nicht starten'), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);

    platform.failKey = false;
    await tester.tap(find.text('Daten löschen und neu beginnen'));
    await tester.pumpAndSettle();
    expect(
      find.text('Der vorhandene Datenbestand wird endgültig gelöscht. Fortfahren?'),
      findsOneWidget,
    );
    await tester.tap(find.text('Bestätigen'));
    await waitForShell(tester);

    expect(find.byType(AppShell), findsOneWidget);
    expect(platform.resetCalls, 1);
    expect(platform.lastDeleteJournal, isTrue);
  });
}
