// bday-1, the join: on your birthday, Home's card for it (Part E) stands
// for the day's birthday row, so Coming up leaves your own birthday out
// while the card shows, as V2BdayHomeDay draws it (Builds 16). With no
// card, the row is there as before.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/home/home_your_card_card.dart';
import 'package:rounds/features/home/home_birthday_row.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_auth.dart';
import '../../../support/fake_birthday_repository.dart';
import '../../../support/fake_clock.dart';
import '../../../support/fake_crew_repository.dart';
import '../../../support/fake_events_repository.dart';
import '../../../support/fake_time_zone.dart';
import '../../events/events_support.dart' show central;
import '../../home/home_support.dart';

void main() {
  const birthday = CalendarDay(2026, 12, 15);

  Future<void> pumpJordansBirthday(
    WidgetTester tester, {
    required bool withCard,
  }) async {
    final auth = FakeAuth.signedInAs(jordan);
    final world = groupOf(
      auth,
      [sam, jordan, alex, riley],
      people: {
        ...fakePeople,
        jordan.id: (firstName: jordan.firstName, birthMonth: 12, birthDay: 15),
      },
    );
    final clock = FakeClock(
      FakeTimeZone.central.momentAt(birthday, const ClockTime(12, 0)),
    );
    final birthdays = FakeBirthdayRepository(
      caller: () => auth.current?.id,
      now: clock.now,
    );
    if (withCard) {
      final card = BirthdayCard(
        planId: 'plan-jordan',
        groupId: world.groupId,
        groupName: 'The Usuals',
        birthday: birthday,
        notes: priyaCardNotes,
      );
      birthdays.cards[jordan.id] = [card];
      birthdays.home[world.groupId] = [YourCard(card)];
      // Not among today's cards, so no envelope comes up over Home.
    }
    final events = FakeEventsRepository.forCrew(
      world.crew,
      caller: () => auth.current?.id,
      clock: clock,
      zone: FakeTimeZone.central,
    );
    // A plan ahead, so Home has its Up next and Coming up shape.
    events.addEvent(
      groupId: world.groupId,
      creatorId: sam.id,
      title: 'Pizza + Mario Kart',
      start: central(const CalendarDay(2026, 12, 18), 19),
    );
    await pumpApp(
      tester,
      auth: auth,
      crew: world.crew,
      events: events,
      birthdays: birthdays,
      clock: clock,
      timeZone: FakeTimeZone.central,
    );
  }

  Finder yourBirthdayRow() => find.descendant(
    of: find.byType(HomeBirthdayRow),
    matching: find.text(strings.homeBirthdayYours),
  );

  testWidgets('with your card on Home, Coming up leaves your birthday out', (
    tester,
  ) async {
    await pumpJordansBirthday(tester, withCard: true);
    expect(find.byType(HomeYourCardCard), findsOneWidget);
    expect(yourBirthdayRow(), findsNothing);
  });

  testWidgets('with no card, Coming up keeps your birthday', (tester) async {
    await pumpJordansBirthday(tester, withCard: false);
    expect(find.byType(HomeYourCardCard), findsNothing);
    expect(yourBirthdayRow(), findsOneWidget);
  });
}
