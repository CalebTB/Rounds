import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/poll/poll_day_row.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_calendar_adder.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_event_photos.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_maps_opener.dart';
import '../../support/fake_nudge_repository.dart';
import '../../support/fake_polls_repository.dart';
import '../../support/fake_time_zone.dart';
import '../event/event_test_kit.dart';

export '../event/event_test_kit.dart';

/// The days Game night offers, as MvpPoll has them: Fri, Dec 4, Sat, Dec 5
/// and Fri, Dec 11, the options `<id>-day-1` to `-3`.
const pollDays = [
  CalendarDay(2026, 12, 4),
  CalendarDay(2026, 12, 5),
  CalendarDay(2026, 12, 11),
];

/// A group with a date poll in it, [me] signed in: [members], all seven
/// test people unless given, in "The Usuals", the first its owner; the
/// clock at noon on Nov 28 in Central; and the polls in memory on the same
/// events (`FakePollsRepository`).
class PollWorld {
  PollWorld(TestPerson me, {List<TestPerson>? members})
    : auth = FakeAuth.signedInAs(me),
      clock = FakeClock(noonInCentral) {
    crew = FakeCrewRepository(caller: () => auth.current?.id, clock: clock);
    groupId = crew.addGroup(
      name: 'The Usuals',
      members: [for (final person in members ?? testPeople) person.id],
    );
    events = FakeEventsRepository(
      caller: () => auth.current?.id,
      groupOf: crew.groupOf,
      clock: clock,
    );
    polls = FakePollsRepository(events);
  }

  final FakeAuth auth;
  final FakeClock clock;
  late final FakeCrewRepository crew;
  late final String groupId;
  late final FakeEventsRepository events;
  late final FakePollsRepository polls;
  final maps = FakeMapsOpener();
  final calendar = FakeCalendarAdder();
  final nudges = FakeNudgeRepository();

  /// Game night as MvpPoll has it: Sam's, at 7 PM in Central on
  /// [pollDays], at Sam's, sent two days before the clock's noon, Nov 28.
  String gameNight({
    TestPerson? host,
    String title = 'Game night',
    List<CalendarDay> days = pollDays,
    ClockTime? time = const ClockTime(19, 0),
    bool noTime = false,
    String? placeName = 'Sam’s',
    String? address = '88 Orchard Lane, Springfield',
    String? note,
  }) => events.addPoll(
    groupId: groupId,
    creatorId: (host ?? sam).id,
    title: title,
    days: days,
    time: noTime ? null : time,
    placeName: placeName,
    address: address,
    note: note,
    createdAt: noonInCentral.subtract(const Duration(days: 2)),
    timeZone: 'America/Chicago',
    dayZone: FakeTimeZone.central,
  );

  /// [people]'s votes, given on their own phones: one per day, in order,
  /// true for Can, false for Can't, null for none.
  void votes(String id, Map<TestPerson, List<bool?>> people) {
    for (final entry in people.entries) {
      for (final (i, vote) in entry.value.indexed) {
        if (vote == null) continue;
        events.putVote(id, '$id-day-${i + 1}', entry.key.id, available: vote);
      }
    }
  }

  /// Pumps the app on [phone] at [textScale], the phone in [timeZone].
  Future<void> pump(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
    FakeTimeZone timeZone = zone,
    FakeEventPhotos? eventPhotos,
  }) => pumpApp(
    tester,
    auth: auth,
    crew: crew,
    events: events,
    polls: polls,
    eventPhotos: eventPhotos,
    maps: maps,
    calendar: calendar,
    nudges: nudges,
    clock: clock,
    timeZone: timeZone,
    phone: phone,
    textScale: textScale,
  );
}

/// A day's row whose count reads [count], matched on the row's own
/// `count` rather than by searching its words: `find.widgetWithText`
/// inside `find.descendant` walks the page again for every candidate, and
/// took seconds a lookup on these pages.
Finder dayRowWith(String count) => find.byWidgetPredicate(
  (widget) => widget is PollDayRow && widget.count == count,
);

/// The button labelled [label], matched on its own `label`, for the same
/// reason.
Finder buttonLabelled(String label) => find.byWidgetPredicate(
  (widget) => widget is AppButton && widget.label == label,
);

/// The row of the day whose weekday and count read [count], on the page.
Finder dayRow(String count) => onEvent(dayRowWith(count));

/// The Can and Can't choice on the row whose count reads [count].
AppChoice<bool> choiceOn(WidgetTester tester, String count) =>
    tester.widget<AppChoice<bool>>(
      find.descendant(
        of: dayRow(count),
        matching: find.byType(AppChoice<bool>),
      ),
    );

/// Taps [label], Can or Can't, on the row whose count reads [count].
Future<void> tapVote(
  WidgetTester tester,
  String count,
  String label, {
  bool settle = true,
}) async {
  final target = find.descendant(of: dayRow(count), matching: find.text(label));
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// The Pick on the row whose count reads [count].
Finder pickOn(String count) => find.descendant(
  of: dayRow(count),
  matching: buttonLabelled(strings.pollPick),
);

/// Taps Pick on the row whose count reads [count], and lets the sheet
/// rise.
Future<void> tapPick(WidgetTester tester, String count) async {
  await tester.ensureVisible(pickOn(count));
  await tester.pumpAndSettle();
  await tester.tap(pickOn(count));
  await tester.pumpAndSettle();
}

/// Lets a toast land without waiting for it to leave.
Future<void> letToastLand(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(AppDurations.durationBase);
  await tester.pump(AppDurations.durationBase);
}
