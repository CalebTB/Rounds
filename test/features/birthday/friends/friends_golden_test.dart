// bday-1, Part B: Home's three cards for friends (V2BdayHome,
// V2BdayHomeLast, V2BdayHomeToday) and the birthday plan page before and
// after the day (V2BdayPlan, V2BdayPlanAfter, the Group card row, and
// from bday-2's join the Wishlist row), light
// and dark, at the usual and the largest text size, as iPhone draws them.
// The full-screen board shots, and the Crew, member and Home screens with
// a plan in them, come with the join (Decided 17).
// Made and checked on Linux only, like the board shots:
//   flutter test --update-goldens test/features/birthday/friends/friends_golden_test.dart
@TestOn('linux')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/home/home_friend_today_card.dart';
import 'package:rounds/features/birthday/home/home_heads_up_card.dart';
import 'package:rounds/features/birthday/home/home_last_call_card.dart';
import 'package:rounds/features/birthday/plan/birthday_plan_page.dart';

import '../../../support/fake_time_zone.dart';
import '../../../support/real_font.dart';
import 'friends_kit.dart';
import 'friends_world.dart';

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
  });

  final sent = FakeTimeZone.central.momentAt(jordanBirthday);
  final before = jordanPlan('group-1', signedCount: 2);
  final after = jordanPlan(
    'group-1',
    signedCount: 3,
    youSigned: true,
    sentAt: sent,
    openedAt: sent.add(const Duration(hours: 9, minutes: 14)),
  );
  final signers = [
    for (final person in testPeople.skip(2).take(5))
      (id: person.id, name: person.firstName),
  ];

  final shots = <(String, CalendarDay, Widget, bool)>[
    (
      'bday_home_heads_up',
      const CalendarDay(2026, 12, 1),
      HomeHeadsUpCard(birthday: HeadsUp(before)),
      true,
    ),
    (
      'bday_home_last_call',
      const CalendarDay(2026, 12, 14),
      HomeLastCallCard(birthday: LastCall(before, signers: signers)),
      true,
    ),
    (
      'bday_home_today',
      jordanBirthday,
      HomeFriendTodayCard(birthday: FriendToday(after)),
      true,
    ),
    (
      'bday_plan',
      const CalendarDay(2026, 12, 1),
      BirthdayPlanPage(
        plan: before,
        today: const CalendarDay(2026, 12, 1),
        groupName: 'The Usuals',
      ),
      false,
    ),
    (
      'bday_plan_after',
      const CalendarDay(2026, 12, 17),
      BirthdayPlanPage(
        plan: after,
        today: const CalendarDay(2026, 12, 17),
        groupName: 'The Usuals',
      ),
      false,
    ),
  ];

  for (final (theme, brightness) in [
    ('light', Brightness.light),
    ('dark', Brightness.dark),
  ]) {
    for (final (size, textScale) in [('', 1.0), ('-largest', 2.0)]) {
      for (final (shot, today, child, scrolls) in shots) {
        final name = '$shot$size';
        testWidgets('$name ($theme) looks as its golden', (tester) async {
          await pumpFriendsPart(
            tester,
            child,
            today: today,
            brightness: brightness,
            width: textScale == 1 ? 390 : 320,
            textScale: textScale,
            scrolls: scrolls,
          );
          await expectLater(
            find.byType(Scaffold),
            matchesGoldenFile('goldens/$theme/$name.png'),
          );
        }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
      }
    }
  }

  testWidgets('nothing is cut off at the largest text size on the '
      'smallest phone (Done when 15)', (tester) async {
    for (final (_, today, child, scrolls) in shots) {
      await pumpFriendsPart(
        tester,
        child,
        today: today,
        width: 320,
        textScale: 3.1,
        scrolls: scrolls,
      );
      expect(tester.takeException(), isNull);
    }
  });
}
