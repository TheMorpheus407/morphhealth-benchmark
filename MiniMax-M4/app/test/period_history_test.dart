import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/ui/screens/period_editor_screen.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import 'support/test_harness.dart';

/// Eingabefeld der obersten Route mit einer bestimmten Beschriftung.
Finder topField(String label) => find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == label,
    );

/// Wählt im Datumsauswahldialog den angegebenen Tag des angezeigten Monats.
Future<void> pickDay(WidgetTester tester, int day) async {
  await tester.tap(find.text(day.toString()));
  await settle(tester);
  await tester.tap(find.text('OK'));
  await settle(tester);
}

void main() {
  testWidgets('Periode bearbeiten, Blutung übernehmen und löschen',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    final today = controller.today;
    late Period period;
    await runAsync(tester, () async {
      period = await controller.app.cycle.savePeriod(
        startDate: today.addDays(-3),
        endDate: today,
        notes: 'Erste Notiz',
      );
    });

    await openTab(tester, 'Zyklus');
    final edit = find.text('Periode bearbeiten');
    await scrollTo(tester, edit);
    await tester.tap(edit);
    await settle(tester);
    expect(find.byType(PeriodEditorScreen), findsOneWidget);
    final list = find.byType(ListView);

    // Notiz ändern und die Blutungsstärke auf alle Tage der Periode anwenden.
    final notes = topField('Notizen');
    await revealIn(tester, notes, list: list);
    expect(tester.widget<TextField>(notes).controller!.text, 'Erste Notiz');
    await tester.enterText(notes, 'Geänderte Notiz');

    final heavy = find.widgetWithText(ChoiceChip, 'Stark');
    await revealIn(tester, heavy, list: list);
    await tester.tap(find.text('Stark'));
    await settle(tester);
    expect(tester.widget<ChoiceChip>(heavy).selected, isTrue);

    final save = find.text('Periode speichern');
    await revealIn(tester, save, list: list);
    await tester.tap(save);
    await waitUntil(
      tester,
      () =>
          controller.app.cycle.periods().single.notes == 'Geänderte Notiz' &&
          controller.app.cycle.bleedingDays().length == 4 &&
          find.byType(PeriodEditorScreen).evaluate().isEmpty,
    );

    final updated = controller.app.cycle.periods().single;
    expect(updated.id, period.id);
    expect(updated.startDate, today.addDays(-3));
    expect(updated.endDate, today);
    expect(updated.lengthInDays, 4);

    final bleeding = controller.app.cycle.bleedingDays();
    expect(bleeding, hasLength(4));
    expect(
      bleeding.every((day) => day.intensity == FlowIntensity.heavy),
      isTrue,
    );
    expect(bleeding.every((day) => day.periodId == period.id), isTrue);

    // Erneut öffnen und mit den zugeordneten Blutungstagen löschen.
    final editAgain = find.text('Periode bearbeiten');
    await scrollTo(tester, editAgain);
    await tester.tap(editAgain);
    await settle(tester);
    await tester.tap(find.byTooltip('Periode löschen'));
    await settle(tester);
    expect(
      find.text(
        'Die Periode und die zugeordneten Blutungstage werden entfernt.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Löschen').last);
    await waitUntil(
      tester,
      () =>
          controller.app.cycle.periods().isEmpty &&
          controller.app.cycle.bleedingDays().isEmpty &&
          find.byType(PeriodEditorScreen).evaluate().isEmpty,
    );

    expect(find.text('Periode bearbeiten'), findsNothing);
    expect(find.text('Periode beginnt hier'), findsOneWidget);
  });

  testWidgets('Historie filtert nach Zeitraum', (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    final today = controller.today;
    final firstOfMonth = today.firstOfMonth;
    final before = firstOfMonth.addDays(-1);
    await runAsync(tester, () async {
      await controller.app.weight.save(
        date: before,
        value: 70,
        unit: WeightUnit.kg,
      );
      await controller.app.weight.save(
        date: firstOfMonth,
        value: 70.5,
        unit: WeightUnit.kg,
      );
      await controller.app.symptoms.save(
        name: 'Bauchschmerzen',
        intensity: 5,
        date: today,
      );
    });

    await tester.tap(find.byTooltip('Historie'));
    await settle(tester);
    expect(find.text('3 Treffer'), findsOneWidget);

    // Von: erster Tag des angezeigten Monats.
    expect(find.byIcon(Icons.date_range), findsNWidgets(2));
    await tester.tap(find.byIcon(Icons.date_range).first);
    await settle(tester);
    expect(find.text('Datum wählen'), findsOneWidget);
    await pickDay(tester, 1);
    expect(find.textContaining('2 Treffer'), findsOneWidget);
    expect(find.textContaining('1 Filter aktiv'), findsOneWidget);

    // Bis: heute.
    await tester.tap(find.byIcon(Icons.date_range).last);
    await settle(tester);
    expect(find.text('Datum wählen'), findsOneWidget);
    await pickDay(tester, today.day);
    expect(find.textContaining('2 Treffer'), findsOneWidget);
    expect(find.text('Bauchschmerzen'), findsOneWidget);

    // Zeitraum zurücksetzen.
    await tester.tap(find.byTooltip('Zurücksetzen'));
    await settle(tester);
    expect(find.text('3 Treffer'), findsOneWidget);
    expect(find.textContaining('Filter aktiv'), findsNothing);
  });
}
