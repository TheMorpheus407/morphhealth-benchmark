import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/main.dart';
import 'package:morphhealth/ui.dart';

void main() {
  testWidgets('Android tap targets have labels and enough space on all tabs', (
    t,
  ) async {
    final semantics = t.ensureSemantics();
    try {
      t.view.devicePixelRatio = 2.625;
      t.view.physicalSize = const Size(1080, 2400);
      final j = Journal(exampleDocument())..select(DateTime(2024, 4, 4));
      await t.pumpWidget(MorphHealth(j));
      await t.pumpAndSettle();
      for (int i = 0; i < 4; i++) {
        await t.tap(find.byType(NavigationDestination).at(i));
        await t.pumpAndSettle();
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      }
    } finally {
      semantics.dispose();
      t.view.resetPhysicalSize();
      t.view.resetDevicePixelRatio();
    }
  });
}
