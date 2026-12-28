// Test pass, in a build that offers it: off, active, grace and lapsed, set
// on the server, with the row, and the pass page, following.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/plus/manage/test_pass_control.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/plus/pass/pass_failure.dart';
import 'package:rounds/features/plus/pass_page/pass_screen.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_group_limits_repository.dart';
import 'plus_row_kit.dart';

/// [phone]'s server turns the group's limits with a test pass.
void _switched(PlusPhone phone) => phone.passes.onTestPass = (id, state) =>
    phone.limits.byGroup[id] = state.isOn
    ? fakePlusGroupLimits
    : fakeFreeGroupLimits;

Finder _choice(String words, {Type on = ManageScreen}) => find.descendant(
  of: find.descendant(
    of: find.byType(on),
    matching: find.byType(TestPassControl),
  ),
  matching: find.text(words),
);

PassState? _picked(WidgetTester tester) => tester
    .widget<AppChoice<PassState>>(find.byType(AppChoice<PassState>))
    .picked;

void main() {
  testWidgets('it turns the group’s Rounds+ on, ends it and takes it away', (
    tester,
  ) async {
    final phone = PlusPhone();
    _switched(phone);
    await phone.openManage(tester, testPassOffered: true);
    expect(_picked(tester), PassState.none);

    await tapAndSettle(tester, _choice(strings.plusPassTestActive));
    expect(onPlus(find.byType(AppChip)), findsOneWidget);
    expect(_picked(tester), PassState.active);

    await tapAndSettle(tester, _choice(strings.plusPassTestLapsed));
    expect(find.text(strings.plusPassEnded), findsOneWidget);

    await tapAndSettle(tester, _choice(strings.plusPassTestOff));
    expect(plusRow(), findsOneWidget);
    expect(phone.passes.testPasses.map((asked) => asked.state), [
      PassState.active,
      PassState.lapsed,
      PassState.none,
    ]);
  });

  testWidgets('a second tap while one is on its way does nothing', (
    tester,
  ) async {
    final phone = PlusPhone();
    await phone.openManage(tester, testPassOffered: true);
    final hold = phone.passes.hold = Completer<void>();
    await tester.ensureVisible(_choice(strings.plusPassTestActive));
    await tester.tap(_choice(strings.plusPassTestActive));
    await tester.pump();
    expect(_picked(tester), PassState.active);
    await tester.tap(_choice(strings.plusPassTestGrace));
    await tester.pump();
    phone.passes.hold = null;
    hold.complete();
    await tester.pumpAndSettle();
    expect(phone.passes.testPasses, hasLength(1));
  });

  testWidgets('refused, it says so and Retry asks again', (tester) async {
    final phone = PlusPhone();
    await phone.openManage(tester, testPassOffered: true);
    phone.passes.failure = const PassFailure(PassFailureKind.testOff);
    await tester.ensureVisible(_choice(strings.plusPassTestActive));
    await tester.tap(_choice(strings.plusPassTestActive));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(strings.plusPassTestFailed), findsOneWidget);
    expect(_picked(tester), PassState.none);

    phone.passes.failure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(phone.passes.testPasses, hasLength(2));
    expect(_picked(tester), PassState.active);
  });

  testWidgets('it is at the foot of the pass page too, which closes once '
      'Rounds+ is off', (tester) async {
    final phone = PlusPhone();
    _switched(phone);
    phone.has(passOf(sam, me: sam));
    await phone.openPass(tester, testPassOffered: true);
    await tapAndSettle(
      tester,
      _choice(strings.plusPassTestOff, on: PassScreen),
    );
    expect(find.byType(PassScreen), findsNothing);
    expect(plusRow(), findsOneWidget);
  });
}
