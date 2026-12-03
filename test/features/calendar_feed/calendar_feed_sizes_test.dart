// Calendar feed and its new-link sheet (MvpCalFeed, MvpCalFeedNew) on the
// smallest and largest phones, at 1x, 2x and the largest text: everything
// can be reached and read, Copy stays reachable beside or under the link,
// and no word breaks.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/calendar_feed/calendar_feed_foot.dart';
import 'package:rounds/features/calendar_feed/calendar_feed_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'calendar_feed_kit.dart';

void main() {
  setUpAll(loadRoboto);
  final sam = testPeople[0];

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('MvpCalFeed: nothing is clipped $where', (tester) async {
        await pumpApp(
          tester,
          auth: FakeAuth.signedInAs(sam),
          phone: phone,
          textScale: scale,
        );
        await openFeed(tester);
        expect(tester.takeException(), isNull);

        // Back: the chevron and "Settings", or the chevron alone when the
        // name doesn't fit (TopBar README).
        await expectReachable(
          tester,
          onFeed(find.byType(TopBarBack)),
          whole: true,
        );
        for (final words in [
          strings.calendarFeedTitle,
          strings.calendarFeedLinkTitle,
          strings.calendarFeedGoogleDelay,
          strings.calendarFeedEvents,
          strings.calendarFeedEventsDetail,
          strings.calendarFeedBirthdays,
          strings.calendarFeedBirthdaysDetail,
        ]) {
          await expectReachable(tester, onFeed(find.text(words)));
        }
        await expectReachable(
          tester,
          onFeed(find.byType(CopyButton)),
          whole: true,
        );
        await expectReachable(
          tester,
          onFeed(appButton(strings.calendarFeedAddApple)),
          whole: true,
        );
        await expectReachable(
          tester,
          onFeed(appButton(strings.calendarFeedAddGoogle)),
          whole: true,
        );
        await expectReachable(
          tester,
          onFeed(find.byType(AppSwitch)),
          whole: true,
        );
        await expectReachable(tester, onFeed(find.byType(CalendarFeedFoot)));
        expectNoBrokenWords(tester, within: find.byType(CalendarFeedScreen));
      });

      testWidgets('MvpCalFeedNew: nothing is clipped $where', (tester) async {
        await pumpApp(
          tester,
          auth: FakeAuth.signedInAs(sam),
          phone: phone,
          textScale: scale,
        );
        await openFeed(tester);
        await tapNewLink(tester);
        expect(tester.takeException(), isNull);

        await expectReachable(
          tester,
          find.text(strings.calendarFeedNewLinkTitle),
        );
        await expectReachable(
          tester,
          find.text(strings.calendarFeedNewLinkMessage),
        );
        await expectReachable(
          tester,
          appButton(strings.calendarFeedNewLinkConfirm),
          whole: true,
        );
        await expectReachable(
          tester,
          appButton(strings.calendarFeedNewLinkCancel),
          whole: true,
        );
        expectNoBrokenWords(tester, within: find.byType(AppSheetPanel));
      });
    }
  }
}
