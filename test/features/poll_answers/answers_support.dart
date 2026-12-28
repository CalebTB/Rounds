// What Everyone's answers' tests share: a group of the seven test people
// with a date poll in it, on a phone whose clock and zone the test sets,
// and ways to open the screen and find its parts.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/poll_answers/answers_cells.dart';
import 'package:rounds/features/poll_answers/answers_grid.dart';
import 'package:rounds/features/poll_answers/answers_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_time_zone.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final riley = testPeople[3];
final casey = testPeople[4];
final morgan = testPeople[5];
final taylor = testPeople[6];

/// Where the polls are made: Central.
const central = FakeTimeZone.central;

/// Thursday, Nov 26, 2026, as MvpHome's "today", so Dec 4 reads DEC on
/// its tile (`dateTileLabel`), as MvpPollGrid draws it.
const thursday = CalendarDay(2026, 11, 26);

/// A day in December 2026.
CalendarDay december(int day) => CalendarDay(2026, 12, day);

/// MvpPollGrid's three days: Fri, Dec 4, Sat, Dec 5 and Fri, Dec 11.
final threeDays = [december(4), december(5), december(11)];

/// MvpPollGridFive's five: Dec 4, 5, 6, 11 and 13.
final fiveDays = [
  december(4),
  december(5),
  december(6),
  december(11),
  december(13),
];

/// V2DaysTenGrid's ten (limits-1): Dec 4, 5, 6, 11, 12, 13, 18, 19, 20
/// and 27.
final tenDays = [
  for (final day in [4, 5, 6, 11, 12, 13, 18, 19, 20, 27]) december(day),
];

/// The seven test people in "The Usuals", Sam its owner, [me] signed in,
/// the clock at noon on [thursday] in Central.
class AnswersWorld {
  AnswersWorld(TestPerson me, {List<TestPerson>? members})
    : auth = FakeAuth.signedInAs(me),
      clock = FakeClock(central.momentAt(thursday, const ClockTime(12, 0))) {
    crew = FakeCrewRepository(caller: () => auth.current?.id, clock: clock);
    groupId = crew.addGroup(
      name: 'The Usuals',
      members: [for (final person in members ?? testPeople) person.id],
    );
    events = FakeEventsRepository.forCrew(
      crew,
      caller: () => auth.current?.id,
      clock: clock,
      zone: central,
    );
  }

  final FakeAuth auth;
  final FakeClock clock;
  late final FakeCrewRepository crew;
  late final String groupId;
  late final FakeEventsRepository events;

  /// Game night, [host]'s poll (Sam's unless said) on [days] at 7 PM in
  /// Central, or with no time when [time] is null and [timed] false. The
  /// host is Can on every day (decision 1).
  String gameNight({
    TestPerson? host,
    List<CalendarDay>? days,
    bool timed = true,
    String title = 'Game night',
  }) => events.addPoll(
    groupId: groupId,
    creatorId: (host ?? sam).id,
    title: title,
    days: days ?? threeDays,
    time: timed ? const ClockTime(19, 0) : null,
    timeZone: 'America/Chicago',
    dayZone: central,
  );

  /// Game night on [tenDays] as V2DaysTenGrid draws it: Sam's poll, six
  /// of seven answered, Alex not yet, and its totals 4, 5, 3, 3, 4, 2, 1,
  /// 3, 2 and 0, Saturday, Dec 5 ahead.
  String tenDayGameNight() {
    const t = true;
    const f = false;
    final id = gameNight(days: tenDays);
    votes(id, sam, [t, t, t, f, f, f, f, f, f, f]);
    votes(id, jordan, [t, t, f, t, t, t, f, t, f, f]);
    votes(id, riley, [f, t, t, f, t, f, t, f, t, f]);
    votes(id, casey, [t, t, f, t, t, f, f, t, f, f]);
    votes(id, morgan, [t, f, t, f, f, t, f, f, t, f]);
    votes(id, taylor, [f, t, f, t, t, f, f, t, f, f]);
    return id;
  }

  /// [person]'s votes on [eventId]'s days, in order: true Can, false
  /// Can't, null left unanswered.
  void votes(String eventId, TestPerson person, List<bool?> each) =>
      votesOf(eventId, person.id, each);

  /// The same, for someone by their id, such as a member who has left.
  void votesOf(String eventId, String personId, List<bool?> each) {
    final options = events.optionsOf(eventId);
    for (final (i, vote) in each.indexed) {
      if (vote == null) continue;
      events.putVote(eventId, options[i].id, personId, available: vote);
    }
  }

  /// Pumps the app on [phone] at [textScale], the phone in [zone].
  Future<void> pump(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
    FakeTimeZone zone = central,
    bool settle = true,
  }) => pumpApp(
    tester,
    auth: auth,
    crew: crew,
    events: events,
    clock: clock,
    timeZone: zone,
    phone: phone,
    textScale: textScale,
    settle: settle,
  );
}

/// Opens Everyone's answers for [eventId] straight from its path, inside
/// the tab at [tab], and lets it settle unless [settle] is false.
Future<void> openAnswers(
  WidgetTester tester,
  String eventId, {
  String tab = AppRoutes.events,
  bool settle = true,
}) async {
  GoRouter.of(
    tester.element(find.byType(AppTabBar)),
  ).go(AppRoutes.answersOn(tab, eventId));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// [finder] on Everyone's answers only.
Finder onAnswers(Finder finder) =>
    find.descendant(of: find.byType(AnswersScreen), matching: finder);

/// The grid.
Finder get grid => onAnswers(find.byType(AnswersGrid));

/// The names down the side, top to bottom.
List<String> namesDown(WidgetTester tester) {
  final names = <String>[];
  for (final avatar in tester.widgetList<AppAvatar>(
    find.descendant(of: grid, matching: find.byType(AppAvatar)),
  )) {
    names.add(avatar.name);
  }
  return names;
}

/// Each row's marks, top to bottom, as true, false or null.
List<List<bool?>> marksDown(WidgetTester tester) {
  final marks = tester
      .widgetList<AnswerMark>(
        find.descendant(of: grid, matching: find.byType(AnswerMark)),
      )
      .map((mark) => mark.vote)
      .toList();
  final days = tester
      .widgetList<AnswersDayTile>(
        find.descendant(of: grid, matching: find.byType(AnswersDayTile)),
      )
      .length;
  return [
    for (var i = 0; i < marks.length; i += days) marks.sublist(i, i + days),
  ];
}

/// The totals under the grid, left to right.
List<int> totalsAcross(WidgetTester tester) => [
  for (final total in tester.widgetList<AnswersTotal>(
    find.descendant(of: grid, matching: find.byType(AnswersTotal)),
  ))
    total.count,
];

/// Which day tiles are tinted, left to right.
List<bool> tintedAcross(WidgetTester tester) => [
  for (final tile in tester.widgetList<AnswersDayTile>(
    find.descendant(of: grid, matching: find.byType(AnswersDayTile)),
  ))
    tile.best,
];

/// The test people's first names, for checks.
String nameOf(TestPerson person) => fakePeople[person.id]!.firstName;
