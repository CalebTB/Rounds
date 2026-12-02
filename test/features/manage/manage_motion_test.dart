// With the phone's Reduce Motion on, Group settings' sheets don't rise:
// they are in place from the first frame and fade in over `duration-fast`,
// and a person tile's pick (Motion 19) still lands.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/manage/transfer_sheet.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import 'manage_test_kit.dart';

void main() {
  testWidgets('Reduce Motion: the Transfer sheet fades in where it rests, '
      'and a pick still lands', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
    await openManage(tester);

    await tester.tap(manageRow(strings.manageTransfer));
    await tester.pump();
    // A quarter of the way into the fade.
    await tester.pump(MotionPlan.fade.duration ~/ 4);
    final first = tester.getRect(find.byType(AppSheetPanel));
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.byType(AppSheetPanel),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, lessThan(1));

    await tester.pump(MotionPlan.fade.duration);
    expect(tester.getRect(find.byType(AppSheetPanel)), first);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(AppSheetPanel)), first);

    await tapAndSettle(
      tester,
      find.descendant(
        of: find.byType(TransferPicker),
        matching: find.widgetWithText(AppPersonTile, 'Jordan'),
      ),
    );
    expect(
      tester
          .widget<AppPersonTile>(find.widgetWithText(AppPersonTile, 'Jordan'))
          .picked,
      isTrue,
    );
    expect(find.text(strings.manageTransferTo('Jordan')), findsWidgets);
  });
}
