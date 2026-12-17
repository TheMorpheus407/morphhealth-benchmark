import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core/clock/clock.dart';
import 'package:morphhealth/core/config/food_api_config.dart';
import 'package:morphhealth/core/crypto/vault_crypto.dart';
import 'package:morphhealth/core/models/local_date.dart';
import 'package:morphhealth/core/models/user_preferences.dart';
import 'package:morphhealth/core/services/backup_service.dart';
import 'package:morphhealth/core/services/food_api_client.dart';
import 'package:morphhealth/core/storage/health_repository.dart';
import 'package:morphhealth/main.dart';
import 'package:morphhealth/platform/android_bridge.dart';
import 'package:morphhealth/state/app_controller.dart';

class _StubTransport implements FoodHttpTransport {
  @override
  Future<FoodHttpResponse> get(
    Uri uri, {
    required Map<String, String> headers,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    return const FoodHttpResponse(
      statusCode: 200,
      body: '{"products":[],"count":0}',
    );
  }
}

void main() {
  testWidgets(
    'MorphHealth German default UI, module visibility, nutrition, cycle, and English switch',
    (tester) async {
      late Directory tmp;
      late AppController controller;

      await tester.runAsync(() async {
        tmp = await Directory.systemTemp.createTemp('mh_widget_test_');
        final clock = OffsetAwareFixedClock.parse('2026-09-23T10:00:00+02:00');
        final repo = await HealthRepository.open(
          dataDir: tmp.path,
          masterKey: VaultCrypto.randomBytes(32),
          clock: clock,
        );
        await repo.replaceWithDocument(
          BackupService.buildSampleDocument(LocalDate(2026, 9, 23)),
        );
        controller = AppController(
          repository: repo,
          clock: clock,
          platformBridge: AndroidPlatformBridge(),
          httpTransport: _StubTransport(),
          defaultFoodConfig: const FoodApiConfig(
            baseUrl: 'https://example.invalid',
            userAgent: 'WidgetTest/1.0',
          ),
        );
      });

      addTearDown(() async {
        await tester.runAsync(() async {
          if (await tmp.exists()) await tmp.delete(recursive: true);
        });
      });

      await tester.pumpWidget(MorphHealthApp(controller: controller));
      await tester.pumpAndSettle();

      // Default German navigation labels
      expect(find.text('Übersicht'), findsOneWidget);
      expect(find.text('Ernährung'), findsWidgets);
      expect(find.text('Zyklus'), findsOneWidget);
      expect(find.text('Körper'), findsOneWidget);
      expect(find.text('Historie'), findsOneWidget);

      // Quick add water (+250 ml): 750 -> 1000 ml
      await tester.runAsync(() => controller.addWater(250));
      await tester.pumpAndSettle();
      expect(find.textContaining('1000 ml'), findsWidgets);

      // Switch to Nutrition tab and verify all 31 nutrients card
      await tester.tap(find.byIcon(Icons.restaurant_outlined).last);
      await tester.pumpAndSettle();
      expect(find.text('Ernährungstagebuch'), findsOneWidget);

      // Switch to Cycle tab and expand personal estimate explanation
      await tester.tap(find.byIcon(Icons.water_drop_outlined).last);
      await tester.pumpAndSettle();
      expect(find.text('Periodentracker'), findsOneWidget);
      await tester.tap(find.text('Erklärung'));
      await tester.pumpAndSettle();
      expect(find.text('Wie entsteht diese Einschätzung?'), findsOneWidget);

      // Switch to History tab and test cross-domain free-text search
      await tester.tap(find.byIcon(Icons.history_outlined).last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Haferflocken');
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.textContaining('Haferflocken'), findsWidgets);

      // Open Settings, switch to English, and hide Cycle module
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Einstellungen'), findsOneWidget);

      await tester.runAsync(() => controller.setLanguage('en'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);

      await tester.runAsync(
        () => controller.toggleModule(HealthModule.cycle, false),
      );
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Navigation now in English and Cycle tab removed
      final navBar = find.byType(NavigationBar);
      expect(find.descendant(of: navBar, matching: find.text('Overview')), findsOneWidget);
      expect(find.descendant(of: navBar, matching: find.text('Nutrition')), findsOneWidget);
      expect(find.descendant(of: navBar, matching: find.text('Cycle')), findsNothing);
      expect(find.descendant(of: navBar, matching: find.text('History')), findsOneWidget);
    },
  );
}
