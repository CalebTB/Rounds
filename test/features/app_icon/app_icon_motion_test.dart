// Motion 63 (design/motion/MotionAppIcon.dc.html): the new check pops in
// from 0.6 on `easePop` in `durationFast` while the old one fades to its
// ring, and with Reduce Motion on the check only fades.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/app_icon/app_icon_choice.dart';
import 'package:rounds/features/app_icon/app_icon_mark.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import 'app_icon_kit.dart';

void main() {
  final sam = testPeople[0];

  Finder markIn(AppIconChoice choice) =>
      find.descendant(of: iconRow(choice), matching: find.byType(AppIconMark));

  /// How big [choice]'s check is drawn: 1 at rest.
  double scaleOf(WidgetTester tester, AppIconChoice choice) {
    final scale = tester.widget<Transform>(
      find.descendant(of: markIn(choice), matching: find.byType(Transform)),
    );
    return scale.transform.entry(0, 0);
  }

  /// How solid [choice]'s check is: the second of the mark's two layers.
  double checkOf(WidgetTester tester, AppIconChoice choice) => tester
      .widgetList<Opacity>(
        find.descendant(of: markIn(choice), matching: find.byType(Opacity)),
      )
      .last
      .opacity;

  Future<void> openAndTapCoral(WidgetTester tester) async {
    await pumpApp(
      tester,
      auth: FakeAuth.signedInAs(sam),
      overrides: appIconOn(
        FakePhoneAppIcon(),
        FakeAppIconRepository(every: true),
      ),
    );
    await openAppIcon(tester);
    await tester.tap(iconRow(AppIconChoice.coral));
    await tester.pump();
  }

  testWidgets('the new check pops in from 0.6 while the old one fades out', (
    tester,
  ) async {
    await openAndTapCoral(tester);
    await tester.pump();
    expect(
      scaleOf(tester, AppIconChoice.coral),
      closeTo(AppIconAmounts.popFrom, 0.01),
    );
    expect(checkOf(tester, AppIconChoice.coral), closeTo(0, 0.01));
    expect(checkOf(tester, AppIconChoice.standard), closeTo(1, 0.01));

    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(
      scaleOf(tester, AppIconChoice.coral),
      greaterThan(AppIconAmounts.popFrom),
    );
    expect(checkOf(tester, AppIconChoice.coral), inExclusiveRange(0, 1));
    // The old check fades where it is: it never shrinks.
    expect(checkOf(tester, AppIconChoice.standard), inExclusiveRange(0, 1));
    expect(scaleOf(tester, AppIconChoice.standard), 1);

    await tester.pump(AppDurations.durationFast);
    expect(scaleOf(tester, AppIconChoice.coral), 1);
    expect(checkOf(tester, AppIconChoice.coral), 1);
    expect(checkOf(tester, AppIconChoice.standard), 0);
    await tester.pumpAndSettle();
  });

  testWidgets('with Reduce Motion on, the check only fades, over the same '
      'time', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await openAndTapCoral(tester);

    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(scaleOf(tester, AppIconChoice.coral), 1);
    expect(checkOf(tester, AppIconChoice.coral), inExclusiveRange(0, 1));

    await tester.pump(AppDurations.durationFast);
    expect(checkOf(tester, AppIconChoice.coral), 1);
    expect(checkOf(tester, AppIconChoice.standard), 0);
    await tester.pumpAndSettle();
  });

  testWidgets('a mark is in place when first built: nothing plays on the way '
      'in', (tester) async {
    await pumpApp(
      tester,
      auth: FakeAuth.signedInAs(sam),
      overrides: appIconOn(
        FakePhoneAppIcon(name: AppIconChoice.mono.phoneName),
        FakeAppIconRepository(every: true),
      ),
    );
    await openAppIcon(tester);
    expect(checkOf(tester, AppIconChoice.mono), 1);
    expect(scaleOf(tester, AppIconChoice.mono), 1);
    expect(checkOf(tester, AppIconChoice.standard), 0);
  });
}
