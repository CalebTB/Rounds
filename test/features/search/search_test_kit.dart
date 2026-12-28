// What the search tests share: Sam's world on the boards (BoardWorld) with
// The Usuals on Rounds+ or not, a search the test fills, and the taps
// that open it.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/search/search_field.dart';
import 'package:rounds/features/search/search_glass.dart';
import 'package:rounds/features/search/search_providers.dart';
import 'package:rounds/features/search/search_results.dart';
import 'package:rounds/features/search/search_screen.dart';

import '../../board_shots/board_world.dart';
import '../events/events_support.dart' show central, saturday;
import '../../support/app_harness.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/fake_maps_opener.dart';
import '../../support/fake_search_repository.dart';
import '../../support/fake_time_zone.dart';
import '../../support/memory_group_plus.dart';

export '../../board_shots/board_world.dart';
export '../../support/fake_group_limits_repository.dart';
export '../../support/fake_search_repository.dart';

/// Sam's app with search behind fakes.
class SearchWorld {
  /// The Usuals with Rounds+ unless [plus] is false; with [moreGroups],
  /// Sam is also in Work Friends and Roommates, neither with Rounds+.
  SearchWorld({bool plus = true, bool moreGroups = false})
    : board = BoardWorld(moreGroups: moreGroups),
      _moreGroups = moreGroups {
    if (plus) limits.byGroup[board.groupId] = fakePlusGroupLimits;
  }

  final BoardWorld board;
  final bool _moreGroups;

  /// Every group is free but those put in `byGroup`.
  final limits = FakeGroupLimitsRepository();
  final remembered = MemoryGroupPlus();
  final search = FakeSearchRepository();
  final maps = FakeMapsOpener();

  String get groupId => board.groupId;

  /// Rounds+ starts or ends for [group] (The Usuals unless said), live.
  void setPlus(bool plus, {String? group}) => limits.change(
    group ?? groupId,
    plus ? fakePlusGroupLimits : fakeFreeGroupLimits,
  );

  /// Pumps the app on Home.
  Future<void> pump(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) => pumpApp(
    tester,
    auth: board.auth,
    crew: board.crew,
    events: board.events,
    money: board.money,
    clock: board.clock,
    timeZone: FakeTimeZone.central,
    online: board.online,
    savedPlans: board.savedPlans,
    groups: _moreGroups ? board.groups : null,
    savedGroups: _moreGroups ? board.savedGroups : null,
    circles: board.circles,
    blocks: board.blocks,
    links: board.links,
    inbox: board.inbox,
    splits: board.splits,
    birthdays: board.birthdays,
    wishlists: board.wishlists,
    chipIns: board.chipIns,
    chat: board.chat,
    groupLimits: limits,
    maps: maps,
    groupPlus: remembered,
    phone: phone,
    textScale: textScale,
    overrides: [searchRepositoryProvider.overrideWithValue(search)],
  );

  /// Pumps the app and opens the Events tab.
  Future<void> openEvents(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    await pump(tester, phone: phone, textScale: textScale);
    await tester.tap(tabBarLabel(strings.tabEvents));
    await tester.pumpAndSettle();
  }

  /// Pumps the app, opens the Events tab and taps the glass.
  Future<void> openSearch(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    await openEvents(tester, phone: phone, textScale: textScale);
    await tester.tap(glass);
    await tester.pumpAndSettle();
  }
}

/// The magnifying glass.
final Finder glass = find.byType(SearchGlass);

/// The search page.
final Finder searchPage = find.byType(SearchScreen);

/// Types [text] in the search field and waits for typing to rest and the
/// answer to land.
Future<void> typeSearch(WidgetTester tester, String text) async {
  await tester.enterText(
    find.descendant(
      of: find.byType(SearchField),
      matching: find.byType(EditableText),
    ),
    text,
  );
  // Past the typing pause, whether or not anything on the page is moving.
  await tester.pump(SearchAmounts.typingPause);
  await tester.pumpAndSettle();
}

/// A message found in the crew chat, or in [eventTitle]'s chat.
FoundMessage foundMessage(
  String id,
  TestPerson writer,
  DateTime writtenAt,
  String body, {
  String? eventId,
  String? eventTitle,
}) => FoundMessage(
  id: id,
  chat: eventId == null ? FoundChat.crew : FoundChat.event,
  writerId: writer.id,
  body: body,
  writtenAt: writtenAt,
  eventId: eventId,
  eventTitle: eventTitle,
);

/// A moment on the boards' clock, in Central.
DateTime centralAt(CalendarDay day, int hour, [int minute = 0]) =>
    FakeTimeZone.central.momentAt(day, ClockTime(hour, minute));

/// What the boards find for "lake" (V2SearchResults, V2SearchAll): five
/// events, three of them Polar plunge on Fri, Jan 1 at 9 AM, Lake day and
/// the cancelled Lake clean-up, all at Pine Lake; eight messages; and two
/// places. Polar plunge is added to [world] as a real event, so its page
/// and the place's sheet can read it. "lak" finds the same.
SearchResults lakeResults(SearchWorld world) {
  const lake = 'Pine Lake';
  const shore = '412 Shore Road, Springfield';
  final plunge = world.board.add(
    'Polar plunge',
    central(const CalendarDay(2027, 1, 1), 9),
    place: lake,
  );
  FoundEvent event(
    String id,
    String title,
    CalendarDay day, {
    bool cancelled = false,
  }) => FoundEvent(
    id: id,
    title: title,
    status: cancelled ? EventStatus.cancelled : EventStatus.scheduled,
    start: central(day, 9),
    placeName: lake,
    address: shore,
  );
  const y = 2026;
  return SearchResults(
    events: [
      event(plunge, 'Polar plunge', const CalendarDay(2027, 1, 1)),
      event('lake-day', 'Lake day', const CalendarDay(y, 7, 18)),
      event(
        'lake-clean-up',
        'Lake clean-up',
        const CalendarDay(y, 6, 6),
        cancelled: true,
      ),
      event('lake-swim', 'Lake swim', const CalendarDay(y, 5, 23)),
      event('lake-hike', 'Lake loop hike', const CalendarDay(y, 4, 11)),
    ],
    messages: [
      foundMessage(
        'm1',
        riley,
        centralAt(saturday, 12, 22),
        'Lake day before it gets cold?',
      ),
      foundMessage(
        'm2',
        taylor,
        centralAt(const CalendarDay(y, 11, 24), 18, 5),
        'I am not getting in that lake in January. I’ll hold the towels.',
        eventId: plunge,
        eventTitle: 'Polar plunge',
      ),
      foundMessage(
        'm3',
        casey,
        centralAt(const CalendarDay(y, 7, 19), 9),
        'Best lake day yet. My shoulders disagree.',
      ),
      foundMessage(
        'm4',
        sam,
        centralAt(const CalendarDay(y, 7, 18), 8),
        'Heading to the lake now. Save me a chair.',
      ),
      foundMessage(
        'm5',
        jordan,
        centralAt(const CalendarDay(y, 7, 16), 8),
        'Who has the big cooler for the lake?',
      ),
      foundMessage(
        'm6',
        alex,
        centralAt(const CalendarDay(y, 7, 2), 8),
        'Is the lake warm enough yet?',
      ),
      foundMessage(
        'm7',
        morgan,
        centralAt(const CalendarDay(y, 6, 5), 8),
        'Lake clean-up is off, they closed the road.',
      ),
      foundMessage(
        'm8',
        riley,
        centralAt(const CalendarDay(y, 5, 24), 8),
        'The lake is so quiet in the morning.',
      ),
    ],
    places: [
      FoundPlace(
        placeName: lake,
        address: shore,
        eventCount: 2,
        lastEventId: plunge,
        lastStart: central(const CalendarDay(2027, 1, 1), 9),
      ),
      FoundPlace(
        placeName: 'Lakeside Cabins',
        address: '9 Birch Loop, Millbrook',
        eventCount: 1,
        lastEventId: 'cabins',
        lastStart: StartsOn(const CalendarDay(y, 3, 14)),
      ),
    ],
  );
}

/// What V2SearchMore finds for "the": the newest twenty messages, with
/// more the server didn't send. The last six are the board's.
SearchResults theResults() {
  const y = 2026;
  final last = [
    (taylor, 12, 'what time is the thing on Saturday?'),
    (jordan, 9, 'the tent is in the trunk already'),
    (alex, 8, 'is the grill at the park free to use?'),
    (casey, 6, 'I can drive the second car'),
    (morgan, 4, 'the early train is cheaper'),
    (riley, 2, 'who is the one with the key?'),
  ];
  return SearchResults(
    messages: [
      for (var i = 0; i < 14; i++)
        foundMessage(
          'the-$i',
          testPeople[i % testPeople.length],
          centralAt(CalendarDay(y, 6, 28 - i), 8),
          'Is the plan still on for the weekend?',
        ),
      for (final (writer, day, body) in last)
        foundMessage(
          'the-may-$day',
          writer,
          centralAt(CalendarDay(y, 5, day), 8),
          body,
        ),
    ],
    moreMessages: true,
  );
}
