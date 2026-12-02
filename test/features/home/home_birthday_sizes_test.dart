// Home's birthday row holds on the smallest, an everyday and the largest
// phone, at the default, twice and the largest text, at 17 days and at the
// month's last day, 30 (Caleb, Dec 2): its words whole, its
// lines ending in "…" only by design, nothing off screen.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/home/home_birthday_row.dart';
import 'package:rounds/features/home/home_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import '../../support/one_line_words.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import '../events/events_support.dart';
import 'home_birthday_test.dart' show birthdayWorld;
import 'home_support.dart';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      for (final (what, born) in [
        ('MvpHome\'s birthday row', december(15)),
        ('a birthday on day 30', december(28)),
      ]) {
        testWidgets('$what: nothing is cut off $where', (tester) async {
          final world = birthdayWorld(born: {jordan: born});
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
          expect(tester.takeException(), isNull);

          await expectReachable(tester, onHome(strings.homeComingUp));
          // Its lines end in "…" when they run long, as an event card's do
          // (MvpHome: one line each), so the row is checked as a card is:
          // inside the screen, its tile whole.
          final row = find.byType(HomeBirthdayRow);
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
          final box = tester.getRect(row);
          expect(box.left, greaterThanOrEqualTo(0));
          expect(box.right, lessThanOrEqualTo(phone.size.width));
          await expectReachable(
            tester,
            find.descendant(
              of: find.byType(HomeBirthdayRow),
              matching: find.byType(DateTile),
            ),
            tappable: false,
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
}
