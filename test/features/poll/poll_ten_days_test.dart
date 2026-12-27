// limits-1, Part C (Done when 9): a poll of ten days, the most a group
// with Rounds+ offers, on the friend's page and the host's
// (V2DaysTenVote, V2DaysTenVoteLarge, V2DaysTenPick). Every day's Can and
// Can't, and every Pick, can be reached whole on the smallest, an
// everyday and the largest phone, at 1x and at the largest text.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/poll/poll_day_row.dart';
import 'package:rounds/features/poll/poll_pick_card.dart';
import 'package:rounds/features/poll/poll_vote_card.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'poll_test_kit.dart';

/// Ten days in December: three weekends and a Sunday.
const tenDays = [
  CalendarDay(2026, 12, 4),
  CalendarDay(2026, 12, 5),
  CalendarDay(2026, 12, 6),
  CalendarDay(2026, 12, 11),
  CalendarDay(2026, 12, 12),
  CalendarDay(2026, 12, 13),
  CalendarDay(2026, 12, 18),
  CalendarDay(2026, 12, 19),
  CalendarDay(2026, 12, 20),
  CalendarDay(2026, 12, 27),
];

/// Game night over [tenDays], Sam's, as [me] sees it, two friends in
/// beside Sam, who can make every day he offered.
({PollWorld world, String id}) tenDayPoll(TestPerson me) {
  const t = true;
  const f = false;
  final world = PollWorld(me);
  final id = world.gameNight(days: tenDays);
  world.votes(id, {
    riley: [f, t, t, f, t, f, t, f, t, f],
    casey: [t, t, f, t, t, f, f, t, f, f],
  });
  return (world: world, id: id);
}

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in [1.0, largestTextScale]) {
      final where = 'on the ${phone.name} at ${scale}x';

      testWidgets('a friend reaches Can and Can\'t for all ten days $where', (
        tester,
      ) async {
        final (:world, :id) = tenDayPoll(jordan);
        await world.pump(tester, phone: phone, textScale: scale);
        await openEvent(tester, id);
        expect(tester.takeException(), isNull);

        final card = onEvent(find.byType(PollVoteCard));
        expect(
          find.descendant(of: card, matching: find.byType(PollDayRow)),
          findsNWidgets(10),
        );
        final choices = find.descendant(
          of: card,
          matching: find.byType(AppChoice<bool>),
        );
        expect(choices, findsNWidgets(10));
        for (var i = 0; i < 10; i++) {
          await expectReachable(tester, choices.at(i), whole: true);
        }
        expect(tester.takeException(), isNull);
      });

      testWidgets('the host reaches Pick for all ten days $where', (
        tester,
      ) async {
        final (:world, :id) = tenDayPoll(sam);
        await world.pump(tester, phone: phone, textScale: scale);
        await openEvent(tester, id);
        expect(tester.takeException(), isNull);

        final picks = find.descendant(
          of: onEvent(find.byType(PollPickCard)),
          matching: find.byType(AppButton),
        );
        expect(picks, findsNWidgets(10));
        for (var i = 0; i < 10; i++) {
          await expectReachable(tester, picks.at(i), whole: true);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('a friend\'s answer on the tenth day is kept', (tester) async {
    final (:world, :id) = tenDayPoll(jordan);
    await world.pump(tester);
    await openEvent(tester, id);
    final last = find
        .descendant(
          of: onEvent(find.byType(PollVoteCard)),
          matching: find.byType(PollDayRow),
        )
        .last;
    await tester.ensureVisible(last);
    await tester.pumpAndSettle();
    // How many can make the tenth day, from its "1 of 7 can".
    int can() => int.parse(
      tester
          .widgetList<Text>(
            find.descendant(of: last, matching: find.textContaining(' can')),
          )
          .single
          .data!
          .split(' ')
          .first,
    );
    final before = can();

    await tester.tap(find.descendant(of: last, matching: find.text('Can')));
    await tester.pumpAndSettle();

    expect(can(), before + 1);
  });
}
