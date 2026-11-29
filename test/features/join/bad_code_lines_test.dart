// Done when: "An expired or mistyped code says so plainly."
//
// On Join or start a group, a mistyped code and an expired one each get
// their own line under the code field, the approved words, and never the
// other's. Each line can be read whole on the smallest and the largest
// phone at the default text and at about 3.1x, iPhone's largest size
// (decision 28), and a screen reader hears it. The code stays in the
// field, ready to fix.
//
// The clock is the app's fake one: the expired code ran out the day
// before testToday. The shake, the ring and the wording of every other
// refusal are in join_or_start_screen_test.dart; the server's side in
// supabase/tests/join_group_test.sql and test/local_stack/.
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'join_or_start_test_world.dart';

void main() {
  setUpAll(loadRoboto);

  final cases = [
    (what: 'a mistyped code', typed: 'k7q2xn', says: strings.joinCodeNotFound),
    (
      what: 'an expired code',
      typed: expiredCode.toLowerCase(),
      says: strings.joinCodeExpired,
    ),
  ];

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in [1.0, largestTextScale]) {
      final where = 'on the ${phone.name} at ${scale}x text';

      for (final (:what, :typed, :says) in cases) {
        testWidgets('$what says so in its own line, read whole and heard; '
            '$where', (tester) async {
          final semantics = tester.ensureSemantics();
          final world = await openJoin(tester, phone: phone, textScale: scale);
          await typeInto(tester, codeField, typed);
          await tester.ensureVisible(mainButton);
          await tester.pumpAndSettle();
          await tester.tap(mainButton);
          await tester.pumpAndSettle();

          expect(world.crew.groupOf(taylor.id), isNull);
          await expectReachable(
            tester,
            under(codeField, says),
            tappable: false,
          );
          final other = says == strings.joinCodeNotFound
              ? strings.joinCodeExpired
              : strings.joinCodeNotFound;
          expect(find.text(other), findsNothing);
          expect(
            find.bySemanticsLabel(RegExp(RegExp.escape(says))),
            findsOneWidget,
          );
          expect(textIn(tester, codeField), typed);
          await expectReachable(tester, mainButton, whole: true);
          expect(tester.takeException(), isNull);
          semantics.dispose();
        });
      }
    }
  }
}
