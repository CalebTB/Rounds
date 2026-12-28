// Motion 68: the Buy screen closes with Rounds+ just turned on, and On pops
// in on the row while its second line opens. Nothing plays before that
// screen is down, on anyone else's phone, or when Rounds+ ends.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/plus/manage/manage_plus_row.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';

import '../../../support/app_harness.dart';
import 'plus_row_kit.dart';

const _line = 'On you · renews Jan 9, 2028';

double _height(WidgetTester tester) =>
    tester.getSize(find.byType(ManagePlusRow)).height;

/// How far On has landed.
double _landed(WidgetTester tester) =>
    tester.widget<AppChip>(onPlus(find.byType(AppChip))).landing?.value ?? 1;

void main() {
  /// The Buy screen is up over [phone]'s Group settings, and Rounds+ has
  /// turned on under it.
  Future<void> bought(WidgetTester tester, PlusPhone phone) async {
    phone.buying(tester).opened(phone.group);
    await tester.pumpAndSettle();
    phone.has(passOf(sam, me: sam));
    await tester.pumpAndSettle();
  }

  testWidgets('the row waits for the Buy screen, then On pops in and the '
      'line opens', (tester) async {
    final phone = PlusPhone();
    await phone.openManage(tester);
    await bought(tester, phone);
    expect(wordsIn(tester, find.byType(ManagePlusRow)), ['Rounds+']);
    final plain = _height(tester);

    phone.buying(tester).closing(phone.group);
    await tester.pump(AppDurations.durationBase * .9);
    expect(onPlus(find.byType(AppChip)), findsNothing);

    await tester.pump(AppDurations.durationBase * .1);
    await tester.pump();
    // The first frame: the chip is there and hasn't landed, and the row has
    // not grown for its line.
    expect(_landed(tester), 0);
    expect(find.text(_line), findsNothing);
    final chip = _height(tester);

    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(_landed(tester), inExclusiveRange(0, 1));
    await tester.pump(AppDurations.durationFast ~/ 4);
    final opening = _height(tester);
    await tester.pumpAndSettle();
    expect(_landed(tester), 1);
    expect(find.text(_line), findsOneWidget);
    expect(opening, inExclusiveRange(plain - .1, _height(tester)));
    expect(chip, lessThan(_height(tester)));
  });

  testWidgets('with Reduce Motion on it only fades in, in its place', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final phone = PlusPhone();
    await phone.openManage(tester);
    await bought(tester, phone);
    phone.buying(tester).closing(phone.group);
    await tester.pump(AppDurations.durationBase);
    await tester.pump();
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    final chip = tester.getRect(onPlus(find.byType(AppChip)));
    final height = _height(tester);
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: onPlus(find.byType(AppChip)),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(tester.getRect(onPlus(find.byType(AppChip))), chip);
    expect(_height(tester), height);
  });

  testWidgets('on everyone else’s phone it is just there', (tester) async {
    final phone = PlusPhone(me: alex);
    await phone.openManage(tester);
    phone.has(passOf(sam, me: alex));
    await tester.pump();
    await tester.pump();
    expect(tester.widget<AppChip>(onPlus(find.byType(AppChip))).landing, null);
    expect(find.text('On Sam · renews Jan 9, 2028'), findsOneWidget);
    final height = _height(tester);
    await tester.pumpAndSettle();
    expect(_height(tester), height);
  });

  testWidgets('a Buy screen closed with nothing bought plays nothing', (
    tester,
  ) async {
    final phone = PlusPhone();
    await phone.openManage(tester);
    phone.buying(tester)
      ..opened(phone.group)
      ..closing(phone.group);
    await tester.pumpAndSettle(AppDurations.durationBase);
    expect(wordsIn(tester, find.byType(ManagePlusRow)), ['Rounds+']);

    // Someone else buys it later.
    phone.has(passOf(jordan, me: sam));
    await tester.pumpAndSettle();
    expect(tester.widget<AppChip>(onPlus(find.byType(AppChip))).landing, null);
  });

  testWidgets('renewing after it ended: the plain row waits under the Buy '
      'screen, not the yellow line', (tester) async {
    final phone = PlusPhone()
      ..has(passOf(sam, me: sam, state: PassState.lapsed, until: since));
    await phone.openManage(tester);
    await bought(tester, phone);
    expect(wordsIn(tester, find.byType(ManagePlusRow)), ['Rounds+']);
    phone.buying(tester).closing(phone.group);
    await tester.pumpAndSettle(AppDurations.durationBase);
    expect(find.text(_line), findsOneWidget);
  });

  testWidgets('when it ends the yellow line is just there', (tester) async {
    final phone = PlusPhone()..has(passOf(sam, me: sam));
    await phone.openManage(tester);
    phone.has(passOf(sam, me: sam, state: PassState.lapsed, until: since));
    await tester.pump();
    await tester.pump();
    expect(find.text(strings.plusPassEndedKept), findsOneWidget);
    final height = _height(tester);
    await tester.pumpAndSettle();
    expect(_height(tester), height);
  });
}
