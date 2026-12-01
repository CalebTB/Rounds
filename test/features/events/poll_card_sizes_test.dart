// A date poll's card holds on the smallest, an everyday and the largest
// phone, at 1x, 2x and 3.1x text (decision 28): on the Events tab and
// under Home's Coming up, with a long title, its "?" tile, its line and
// Vote can all be seen, and no word breaks; the title and the line end in
// "…" by design.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/events/event_card.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/events/poll_date_tile.dart';
import 'package:rounds/features/home/coming_up_card.dart';
import 'package:rounds/features/home/home_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import '../../support/one_line_words.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../home/home_support.dart';
import 'events_support.dart';

/// A title as long as the server takes: 60 characters.
const longTitle =
    'Saturday Morning Pancake Supper Club Annual Holiday Bash!!!!';

/// Friendsgiving today, then a long poll offering five days, waiting on
/// Jordan's vote.
EventsWorld pollWorld() {
  final world = EventsWorld.of(jordan, [sam, jordan, alex, riley]);
  world.add('Friendsgiving', central(saturday, 17), place: 'Jordan’s place');
  world.events.addPoll(
    groupId: world.groupId,
    creatorId: sam.id,
    title: longTitle,
    days: [
      for (final day in [4, 5, 6, 11, 13]) december(day),
    ],
    time: const ClockTime(19, 0),
    dayZone: FakeTimeZone.central,
  );
  return world;
}

/// Checks the poll card in [card] can be seen whole: its tile and Vote,
/// and its line, which may end in "…" as an event card's details do.
Future<void> expectPollCardReachable(WidgetTester tester, Finder card) async {
  for (final part in [
    find.descendant(of: card, matching: find.byType(PollDateTile)),
    find.descendant(of: card, matching: find.text(strings.eventCardPollVote)),
  ]) {
    await expectReachable(tester, part, tappable: false);
  }
  final line = find.descendant(
    of: card,
    matching: find.text('Picking a day · 5 to choose from'),
  );
  expect(line, findsOneWidget);
  final lineBox = tester.getRect(line);
  final cardBox = tester.getRect(card);
  expect(
    lineBox.left >= cardBox.left && lineBox.right <= cardBox.right,
    isTrue,
  );
  final box = tester.getRect(card);
  expect(box.left, greaterThanOrEqualTo(0));
  expect(
    box.right,
    lessThanOrEqualTo(
      tester.view.physicalSize.width / tester.view.devicePixelRatio,
    ),
  );
}

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('the Events tab\'s poll card: nothing is cut off $where', (
        tester,
      ) async {
        await pollWorld().openEvents(tester, phone: phone, textScale: scale);
        expect(tester.takeException(), isNull);
        await expectPollCardReachable(
          tester,
          find.descendant(
            of: find.byType(EventsScreen),
            matching: find.ancestor(
              of: find.byType(PollDateTile),
              matching: find.byType(EventCard),
            ),
          ),
        );
        expectNoBrokenWordsWithEllipses(
          tester,
          within: find.byType(EventsScreen),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('Home\'s poll card under Coming up: nothing is cut off '
          '$where', (tester) async {
        await pollWorld().pump(tester, phone: phone, textScale: scale);
        expect(tester.takeException(), isNull);
        await expectPollCardReachable(
          tester,
          find.descendant(
            of: find.byType(HomeScreen),
            matching: find.ancestor(
              of: find.byType(PollDateTile),
              matching: find.byType(ComingUpCard),
            ),
          ),
        );
        expectNoBrokenWordsWithEllipses(
          tester,
          within: find.byType(HomeScreen),
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
