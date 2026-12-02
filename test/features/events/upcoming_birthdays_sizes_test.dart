// Birthdays on the Events tab's Upcoming hold on the smallest and the
// largest phone, at 1x, 2x and 3.1x text (decision 28): each row inside
// the screen with its tile whole, as an event card is, its lines ending in
// "…" only by design, and no word broken.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/home/home_birthday_row.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import '../../support/one_line_words.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import '../home/home_birthday_test.dart' show birthdayWorld;
import '../home/home_support.dart';
import 'events_support.dart';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      for (final (what, withEvents) in [
        ('among the events', true),
        ('with no events', false),
      ]) {
        testWidgets('birthdays $what: nothing is cut off $where', (
          tester,
        ) async {
          // Your own today, under This week; Jordan's on day 30.
          final world = birthdayWorld(
            born: {sam: saturday, jordan: december(28)},
            events: withEvents ? null : const [],
          );
          await pumpApp(
            tester,
            auth: world.auth,
            crew: world.crew,
            events: world.events,
            clock: world.clock,
            timeZone: FakeTimeZone.central,
            phone: phone,
            textScale: scale,
          );
          await tester.tap(tabBarLabel(strings.tabEvents));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final rows = find.descendant(
            of: find.byType(EventsScreen),
            matching: find.byType(HomeBirthdayRow),
          );
          expect(rows, findsNWidgets(2));
          for (var i = 0; i < 2; i++) {
            final row = rows.at(i);
            await tester.ensureVisible(row);
            await tester.pumpAndSettle();
            final box = tester.getRect(row);
            expect(box.left, greaterThanOrEqualTo(0));
            expect(box.right, lessThanOrEqualTo(phone.size.width));
            await expectReachable(
              tester,
              find.descendant(of: row, matching: find.byType(DateTile)),
              tappable: false,
            );
          }
          // Its lines end in "…" when they run long, as an event card's
          // do: no word inside them is cut.
          expectNoBrokenWordsWithEllipses(
            tester,
            within: find.byType(EventsScreen),
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
