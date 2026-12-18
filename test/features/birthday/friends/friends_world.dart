// What Part B's tests share (bday-1, friends before the day): Sam signed
// in to "The Usuals" with Jordan, whose birthday is Tuesday, Dec 15, 2026,
// and Alex and Riley; Jordan's plan open in the fake; the clock on a day
// the test picks, in Central time.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_auth.dart';
import '../../../support/fake_birthday_repository.dart';
import '../../../support/fake_clock.dart';
import '../../../support/fake_crew_repository.dart';
import '../../../support/fake_events_repository.dart';
import '../../../support/fake_time_zone.dart';
import '../../events/events_support.dart';
import '../../home/home_support.dart';

/// Jordan's birthday on the boards' day.
const jordanBirthday = CalendarDay(2026, 12, 15);

/// Jordan's plan's id.
const jordanPlanId = 'plan-jordan';

/// The world a test runs in.
typedef FriendsWorld = ({
  FakeAuth auth,
  HomeCrew crew,
  String groupId,
  FakeEventsRepository events,
  FakeBirthdayRepository birthdays,
  FakeClock clock,
});

/// Sam's world at noon Central on [today], Jordan born Dec 15, with Pizza
/// + Mario Kart on Thu, Dec 3 (Up next) and the Holiday party on Sat, Dec
/// 12 under Coming up, unless [today] is after them.
FriendsWorld friendsWorld({
  CalendarDay today = const CalendarDay(2026, 12, 1),
}) {
  final auth = FakeAuth.signedInAs(sam);
  final world = groupOf(
    auth,
    [sam, jordan, alex, riley],
    people: {
      ...fakePeople,
      jordan.id: (
        firstName: jordan.firstName,
        birthMonth: jordanBirthday.month,
        birthDay: jordanBirthday.day,
      ),
    },
  );
  final clock = FakeClock(
    FakeTimeZone.central.momentAt(today, const ClockTime(12, 0)),
  );
  final events = FakeEventsRepository.forCrew(
    world.crew,
    caller: () => auth.current?.id,
    clock: clock,
    zone: FakeTimeZone.central,
  );
  for (final (title, day) in [
    ('Pizza + Mario Kart', december(18)),
    ('Holiday party', december(20)),
  ]) {
    final id = events.addEvent(
      groupId: world.groupId,
      creatorId: sam.id,
      title: title,
      start: central(day, 19),
    );
    events.putAnswer(id, sam.id, RsvpResponse.going);
  }
  final birthdays = FakeBirthdayRepository(
    caller: () => auth.current?.id,
    now: clock.now,
  );
  return (
    auth: auth,
    crew: world.crew,
    groupId: world.groupId,
    events: events,
    birthdays: birthdays,
    clock: clock,
  );
}

/// Jordan's plan in [groupId], as the boards draw it for three friends.
BirthdayPlan jordanPlan(
  String groupId, {
  int signedCount = 1,
  bool youSigned = false,
  DateTime? sentAt,
  DateTime? openedAt,
}) => BirthdayPlan(
  id: jordanPlanId,
  groupId: groupId,
  personId: jordan.id,
  personName: jordan.firstName,
  birthday: jordanBirthday,
  opensAt: FakeTimeZone.central.momentAt(const CalendarDay(2026, 12, 1)),
  sendsAt: FakeTimeZone.central.momentAt(jordanBirthday),
  closesAt: FakeTimeZone.central.momentAt(const CalendarDay(2026, 12, 22)),
  signedCount: signedCount,
  groupSize: 3,
  youSigned: youSigned,
  sentAt: sentAt,
  openedAt: openedAt,
);

/// Puts [plan] in the world, with [home] on Home (none when null).
void putPlan(FriendsWorld world, BirthdayPlan plan, {HomeBirthday? home}) {
  world.birthdays.plans[plan.id] = plan;
  world.birthdays.home[world.groupId] = [?home];
}

/// The app on [world], at the everyday phone's size unless [phone] says.
Future<void> pumpFriends(
  WidgetTester tester,
  FriendsWorld world, {
  Phone phone = everydayPhone,
  double textScale = 1,
}) => pumpApp(
  tester,
  auth: world.auth,
  crew: world.crew,
  events: world.events,
  birthdays: world.birthdays,
  clock: world.clock,
  timeZone: FakeTimeZone.central,
  phone: phone,
  textScale: textScale,
);
