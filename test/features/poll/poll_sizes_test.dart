// A poll's page and its sheets hold on the smallest, an everyday and the
// largest phone, at 1x, 2x and 3.1x text (Sprint 1, decision 28): every
// line readable, the choices and buttons whole, no word broken unless it
// is wider than its whole box, nothing cut short. With five days, the
// most a poll offers, and the longest words a poll can have. Words are
// checked on the page and its sheet only: the tab under the page is
// another screen's.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_page.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/poll/poll_pick_card.dart';
import 'package:rounds/features/poll/poll_unanswered_card.dart';
import 'package:rounds/features/poll/poll_vote_card.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'poll_test_kit.dart';

/// The longest words, each within the server's limits.
const longTitle = 'Board games, takeout and a very long walk round the lake';
const longPlace = 'The big barn at the end of Old Mill Road, past the pond';
const longAddress =
    'Apartment 4B, 2140 North Maplewood Boulevard, Springfield Heights, '
    'Illinois 62704. Buzz twice, then come round the back.';

/// Five days, Tue, Dec 1 to Sat, Dec 5.
const fiveDays = [
  CalendarDay(2026, 12, 1),
  CalendarDay(2026, 12, 2),
  CalendarDay(2026, 12, 3),
  CalendarDay(2026, 12, 4),
  CalendarDay(2026, 12, 5),
];

/// The page's column: the screen less its `space-4` margins and the
/// details' `space-1` in from them.
double lineRoom(Phone phone) =>
    phone.size.width -
    AppSpacing.space4 * 2 -
    AppSpacing.space1 * 2 -
    AppSizes.iconSm -
    AppSpacing.space3;

/// A sheet's header words: the panel less its `space-6` sides, the close
/// button's target and its gap.
double sheetRoom(Phone phone) =>
    phone.size.width -
    AppSpacing.space6 * 2 -
    AppSizes.tapMin -
    AppSpacing.space3;

/// The words among [rooms]' that hold a word wider than all the room they
/// could ever have at this phone's size: the only words that may break.
Set<String> widerThanTheirBox(WidgetTester tester, Map<Finder, double> rooms) {
  final wider = <String>{};
  for (final entry in rooms.entries) {
    for (final paragraph in tester.renderObjectList<RenderParagraph>(
      find.descendant(
        of: entry.key,
        matching: find.byType(RichText),
        matchRoot: true,
      ),
    )) {
      if (paragraph.getMinIntrinsicWidth(double.infinity) > entry.value) {
        wider.add(paragraph.text.toPlainText());
      }
    }
  }
  return wider;
}

/// The longest poll, [host]'s, offering five days, with votes from some.
({PollWorld world, String id}) longest(TestPerson host, TestPerson me) {
  final world = PollWorld(me);
  final id = world.gameNight(
    host: host,
    title: longTitle,
    days: fiveDays,
    placeName: longPlace,
    address: longAddress,
  );
  world.votes(id, {
    jordan: [true, false, true, true, false],
    riley: [true, true, false, true, true],
  });
  return (world: world, id: id);
}

Set<String> pageExemptions(WidgetTester tester, Phone phone) =>
    widerThanTheirBox(tester, {
      onEvent(find.text(longPlace)): lineRoom(phone),
      onEvent(find.text(longAddress)): lineRoom(phone),
    });

void main() {
  setUpAll(loadRoboto);

  for (final phone in [everydayPhone, largestPhone]) {
    testWidgets('on the ${phone.name} at 1x, "Taylor hasn\'t answered" sits '
        'on one line beside Nudge, as MvpPollHost draws "Alex hasn\'t '
        'answered"', (tester) async {
      final world = PollWorld(sam);
      final id = world.gameNight();
      await world.pump(tester, phone: phone);
      await openEvent(tester, id);

      final title = onEvent(find.text(strings.pollNotAnswered('Taylor')));
      await tester.ensureVisible(title);
      await tester.pumpAndSettle();
      final style = AppTextStyles.bodyStrong;
      final oneLine = style.fontSize! * (style.height ?? 1);
      expect(tester.getSize(title).height, lessThan(oneLine * 1.5));
    });
  }

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('MvpPoll with five days and the longest words: nothing is '
          'clipped $where', (tester) async {
        final (:world, :id) = longest(sam, alex);
        await world.pump(tester, phone: phone, textScale: scale);
        await openEvent(tester, id);
        expect(tester.takeException(), isNull);

        await expectReachable(tester, onEvent(find.byType(TopBarBack)));
        // The heading's own title: the bar carries the name too, once the
        // heading has scrolled away.
        await expectReachable(
          tester,
          find.descendant(
            of: find.byType(EventPageHeading),
            matching: find.text(longTitle),
          ),
          tappable: false,
        );
        for (final words in [
          strings.pollPickingChip,
          'Day not set yet · 7 PM',
          strings.eventHostedBy('Sam'),
          strings.pollVoteHeading,
          strings.pollVoteHostPicks('Sam'),
          strings.pollVoteStart,
        ]) {
          await expectReachable(
            tester,
            onEvent(find.text(words)),
            tappable: false,
          );
        }
        final choices = find.descendant(
          of: onEvent(find.byType(PollVoteCard)),
          matching: find.byType(AppChoice<bool>),
        );
        expect(choices, findsNWidgets(5));
        for (var i = 0; i < 5; i++) {
          await expectReachable(tester, choices.at(i), whole: true);
        }
        await expectReachable(
          tester,
          onEvent(find.text(strings.pollAnswersLink)),
        );
        expectNoBrokenWords(
          tester,
          within: find.byType(EventScreen),
          widerThanBox: pageExemptions(tester, phone),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpPollHost with five days: nothing is clipped $where', (
        tester,
      ) async {
        final (:world, :id) = longest(sam, sam);
        await world.pump(tester, phone: phone, textScale: scale);
        await openEvent(tester, id);
        expect(tester.takeException(), isNull);

        await expectReachable(tester, moreButton, whole: true);
        for (final words in [
          strings.eventYoureHosting,
          strings.pollPickHeading,
          strings.pollPickAnswered(3, 7),
          strings.pollVoteYours,
        ]) {
          await expectReachable(
            tester,
            onEvent(find.text(words)),
            tappable: false,
          );
        }
        final picks = find.descendant(
          of: onEvent(find.byType(PollPickCard)),
          matching: find.byType(AppButton),
        );
        expect(picks, findsNWidgets(5));
        for (var i = 0; i < 5; i++) {
          await expectReachable(tester, picks.at(i), whole: true);
        }
        final nudges = find.descendant(
          of: onEvent(find.byType(PollUnansweredCard)),
          matching: find.byType(NudgeButton),
        );
        expect(nudges, findsNWidgets(4));
        for (var i = 0; i < 4; i++) {
          await expectReachable(tester, nudges.at(i), whole: true);
        }
        expectNoBrokenWords(
          tester,
          within: find.byType(EventScreen),
          widerThanBox: pageExemptions(tester, phone),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpPollPick, the confirm sheet: nothing is clipped $where', (
        tester,
      ) async {
        final (:world, :id) = longest(sam, sam);
        await world.pump(tester, phone: phone, textScale: scale);
        await openEvent(tester, id);

        final pick = find
            .descendant(
              of: onEvent(find.byType(PollPickCard)),
              matching: find.byType(AppButton),
            )
            .first;
        await tester.ensureVisible(pick);
        await tester.pumpAndSettle();
        await tester.tap(pick);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final sheet = find.byType(AppSheetPanel);
        final title = find.descendant(
          of: sheet,
          matching: find.textContaining('Set it for'),
        );
        await expectReachable(tester, title, tappable: false);
        await expectReachable(
          tester,
          find.descendant(
            of: sheet,
            matching: find.textContaining('Everyone is told the day.'),
          ),
          tappable: false,
        );
        await expectReachable(
          tester,
          buttonLabelled(strings.pollPickConfirm),
          whole: true,
        );
        await expectReachable(
          tester,
          buttonLabelled(strings.pollPickNotYet),
          whole: true,
        );
        expectNoBrokenWords(
          tester,
          within: sheet,
          widerThanBox: widerThanTheirBox(tester, {title: sheetRoom(phone)}),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('a cancelled poll: nothing is clipped $where', (
        tester,
      ) async {
        final (:world, :id) = longest(sam, sam);
        await world.events.cancel(id);
        await world.pump(tester, phone: phone, textScale: scale);
        await openEvent(tester, id);
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(
          tester,
          within: find.byType(EventScreen),
          widerThanBox: pageExemptions(tester, phone),
        );
      });
    }
  }
}
