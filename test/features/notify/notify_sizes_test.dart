// Allow notifications on the smallest and the largest phone, at 1x, 2x
// and about 3.1x text (decision 28), with text measured in Roboto: every
// line can be read, both buttons can be reached and tapped, nothing
// overflows and no word breaks.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/notify/notify_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_pushes.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../../support/router_path.dart';

/// The words that may break inside a word: "Turn on notifications" at
/// about 3.1x on the smallest phone, where "notifications" in `headline`
/// is wider than the whole button's room for its label (320 less the
/// screen's `space-6` margins and the button's `space-5` padding, 232 pt),
/// as Join's longest group name is in its button.
Set<String> widerThanTheirBox(Phone phone, double scale) => {
  if (phone == smallestPhone && scale == largestTextScale) strings.notifyTurnOn,
};

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('every line and both buttons can be reached $where', (
        tester,
      ) async {
        final permission = FakePushPermission();
        await pumpApp(
          tester,
          auth: FakeAuth.signedInAs(testPeople[0]),
          notifyAsk: FakeNotifyAskStore(wasAsked: false),
          pushPermission: permission,
          phone: phone,
          textScale: scale,
        );
        expect(find.byType(NotifyScreen), findsOneWidget);

        for (final words in [
          strings.notifyTitle,
          strings.notifyNote('Rounds'),
          strings.notifyRemindersTitle,
          strings.notifyRemindersNote,
          strings.notifyAnswersTitle,
          strings.notifyAnswersNote,
          strings.notifyBirthdaysTitle,
          strings.notifyBirthdaysNote,
          strings.notifyPaybacksTitle,
          strings.notifyPaybacksNote,
        ]) {
          await expectReachable(tester, find.text(words), tappable: false);
        }
        await expectReachable(
          tester,
          find.text(strings.notifyTurnOn),
          whole: true,
        );
        await expectReachable(
          tester,
          find.text(strings.notifyNotNow),
          whole: true,
        );
        expectNoBrokenWords(
          tester,
          widerThanBox: widerThanTheirBox(phone, scale),
        );
        expect(tester.takeException(), isNull);

        // Not now still works from where it is at this size.
        await tester.tap(find.text(strings.notifyNotNow));
        await tester.pumpAndSettle();
        expect(routerPath(tester), AppRoutes.home);
        expect(permission.requests, 0);
      });
    }
  }
}
