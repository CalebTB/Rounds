// Cancel's sheet, the cancelled event's page, its card on the Events tab
// and Edit event's Cancel event row hold on the smallest and the largest
// phone at the default, twice and the largest text: nothing is clipped,
// everything tappable can be reached, and no word is broken.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/cancelled_banner.dart';
import 'package:rounds/features/events/event_card.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'event_sizes_test.dart' show sheetRoom, widerThanTheirBox;
import 'event_test_kit.dart';

const title = 'Friendsgiving potluck and games';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('the cancel sheet: nothing is clipped $where', (
        tester,
      ) async {
        final world = EventWorld(jordan);
        final id = world.friendsgiving(title: title);
        await world.pump(tester, phone: phone, textScale: scale);
        await openEvent(tester, id);
        await tester.tap(moreButton);
        await tester.pumpAndSettle();
        await expectReachable(tester, find.text(strings.eventCancel));
        await tester.tap(find.text(strings.eventCancel));
        await tester.pumpAndSettle();

        final sheet = find.byType(AppSheetPanel);
        Finder inSheet(String text) =>
            find.descendant(of: sheet, matching: find.text(text));
        await expectReachable(
          tester,
          inSheet(strings.eventCancelTitle(title)),
          tappable: false,
        );
        await expectReachable(
          tester,
          inSheet(strings.eventCancelBody),
          tappable: false,
        );
        await expectReachable(tester, inSheet(strings.eventCancelConfirm));
        await expectReachable(tester, inSheet(strings.eventCancelKeep));
        expectNoBrokenWords(
          tester,
          within: sheet,
          // "Friendsgiving" at the largest text on the smallest phone is
          // wider than all the room a sheet's title has, as on the More
          // menu (event_sizes_test.dart).
          widerThanBox: widerThanTheirBox(tester, {
            inSheet(strings.eventCancelTitle(title)): sheetRoom(phone),
          }),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('a cancelled event\'s page: nothing is clipped $where', (
        tester,
      ) async {
        final world = EventWorld(alex);
        final id = world.friendsgiving(title: title);
        await world.events.cancelAs(id, jordan.id);
        await world.pump(tester, phone: phone, textScale: scale);
        await openEvent(tester, id);

        await expectReachable(
          tester,
          onEvent(find.byType(CancelledBanner)),
          tappable: false,
        );
        await expectReachable(
          tester,
          onEvent(find.text(strings.eventCancelledTold)),
          tappable: false,
        );
        await expectReachable(
          tester,
          onEvent(find.text(strings.eventWhoWasComing)),
          tappable: false,
        );
        expectNoBrokenWords(tester, within: find.byType(CancelledBanner));
        expectNoBrokenWords(tester, within: onEvent(find.text(title)));
        expect(tester.takeException(), isNull);
      });

      testWidgets('a cancelled card on the Events tab: nothing is clipped '
          '$where', (tester) async {
        final world = EventWorld(alex);
        // A card's title keeps to one line and ends in "…" (Card README):
        // the board's own here.
        final id = world.friendsgiving(title: 'Trivia night');
        await world.events.cancelAs(id, jordan.id);
        await world.pump(tester, phone: phone, textScale: scale);
        await tester.tap(tabBarLabel(strings.tabEvents));
        await tester.pumpAndSettle();

        final card = find.byType(EventCard);
        await expectReachable(tester, card);
        await expectReachable(
          tester,
          find.descendant(
            of: card,
            matching: find.text(strings.eventChipCancelled),
          ),
          tappable: false,
        );
        await expectReachable(
          tester,
          find.descendant(
            of: card,
            matching: find.text(strings.eventCardCancelledBy('Jordan')),
          ),
          tappable: false,
        );
        expectNoBrokenWords(tester, within: card);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Edit event\'s Cancel event row can be reached $where', (
        tester,
      ) async {
        final world = EventWorld(jordan);
        final id = world.friendsgiving(title: title);
        await world.pump(tester, phone: phone, textScale: scale);
        await openEvent(tester, id);
        GoRouter.of(
          tester.element(find.byType(AppTabBar)),
        ).push(AppRoutes.editEvent(id));
        await tester.pumpAndSettle();

        final row = find.widgetWithText(AppListRow, strings.eventCancel);
        await expectReachable(tester, row);
        final repeats = find.widgetWithText(
          AppListRow,
          strings.eventFormRepeatsLabel,
        );
        await expectReachable(tester, repeats);
        expectNoBrokenWords(tester, within: row);
        expectNoBrokenWords(tester, within: repeats);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
