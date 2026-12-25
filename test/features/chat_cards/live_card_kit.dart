// Chat piece 5's live cards on fakes: The Usuals' crew chat as Casey reads
// it, with Jordan's message and the line for the event or date poll made
// from it (Chat piece 4's `event_made` and `poll_started`).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/app_harness.dart';
import '../../support/fake_live_chat_cards.dart';
import '../chat/chat_test_kit.dart';
import '../chat/crew_chat_kit.dart';
import '../headcount/headcount_kit.dart' show casey;

/// The plan every test makes.
const lakeDay = 'Lake day';

/// Sat, Dec 19, and the days after it.
const dec19 = CalendarDay(2026, 12, 19);
const dec20 = CalendarDay(2026, 12, 20);
const dec21 = CalendarDay(2026, 12, 21);
const dec22 = CalendarDay(2026, 12, 22);

/// The Usuals' seven, Casey on this phone.
ChatWorld cardWorld() => ChatWorld(casey);

extension LiveCardWorld on ChatWorld {
  /// Jordan's "Lake day" on Sat, Dec 19 at 6 PM at Sam's place, made from
  /// Jordan's message in the crew chat at 11:43 AM, with [answered].
  String makeLakeDay({
    Map<TestPerson, RsvpResponse> answered = const {},
    String id = 'lake',
  }) {
    addLake(id);
    for (final entry in answered.entries) {
      events.putAnswer(id, entry.key.id, entry.value);
    }
    _madeFrom(ChatMade.event, id);
    return id;
  }

  /// Jordan's "Lake day" alone, with no line in the chat yet.
  void addLake(String id) {
    events.addEvent(
      id: id,
      groupId: groupId,
      creatorId: jordan.id,
      title: lakeDay,
      start: StartsAt(zone.momentAt(dec19, const ClockTime(18, 0))),
      placeName: 'Sam’s place',
      dayZone: zone,
    );
  }

  /// Jordan's date poll for "Lake day" on [days] at 6 PM, started from
  /// Jordan's message (Jordan Can on every day, as the host is),
  /// or the poll alone, with no [line] in the chat yet.
  String startLakePoll({
    List<CalendarDay> days = const [dec19, dec20, dec21],
    String id = 'poll',
    bool line = true,
  }) {
    events.addPoll(
      id: id,
      groupId: groupId,
      creatorId: jordan.id,
      title: lakeDay,
      days: days,
      time: const ClockTime(18, 0),
      dayZone: zone,
    );
    if (line) _madeFrom(ChatMade.poll, id);
    return id;
  }

  /// A plan of [made] the reader can't see: another group's.
  String makeElsewhere(ChatMade made) {
    final other = crew.addGroup(name: 'Others', members: [jordan.id]);
    events.addEvent(
      id: 'elsewhere',
      groupId: other,
      creatorId: jordan.id,
      title: 'Secret',
      start: StartsAt(zone.momentAt(dec19, const ClockTime(18, 0))),
      dayZone: zone,
    );
    _madeFrom(made, 'elsewhere');
    return 'elsewhere';
  }

  void _madeFrom(ChatMade made, String madeId) {
    final source = sayInCrew(
      jordan,
      'Lake day Saturday?',
      central(11, 28, 11, 43),
      id: 'm-$madeId',
    );
    lineFor(madeId, sourceId: source.id, made: made);
  }

  /// The crew chat's line for [madeId], which [by] (Jordan) made from [sourceId]'s
  /// message, or from the + with none, at [at] (11:44 AM).
  void lineFor(
    String madeId, {
    required String? sourceId,
    ChatMade made = ChatMade.event,
    TestPerson? by,
    DateTime? at,
  }) => chat.addLine(
    crewChatKey,
    ChatLineMade(
      actorId: (by ?? jordan).id,
      actorName: (by ?? jordan).firstName,
      made: made,
      sourceId: sourceId,
      madeId: madeId,
    ),
    sentAt: at ?? central(11, 28, 11, 44),
    id: 'line-$madeId',
  );

  /// The card read on this world's fakes, to see or fail its reads.
  FakeLiveChatCards liveCards() => FakeLiveChatCards(
    events: events,
    crew: crew,
    caller: () => auth.current?.id,
  );

  /// [openCrewChat], with the cards read from [cards].
  Future<void> openCrewChatWith(
    WidgetTester tester,
    FakeLiveChatCards cards, {
    Phone phone = everydayPhone,
    double textScale = 1,
    bool settle = true,
  }) async {
    await pumpApp(
      tester,
      phone: phone,
      textScale: textScale,
      auth: auth,
      crew: crew,
      events: events,
      limits: limits,
      chat: chat,
      headcounts: headcounts,
      chatPolls: chatPolls,
      chatCards: cards,
      chatOutbox: outbox,
      chatCopies: copies,
      online: online,
      clock: clock,
      timeZone: zone,
      ids: ids,
    );
    _pushCrewChat(tester);
    if (settle) await tester.pumpAndSettle();
  }

  /// Opens the crew chat again from Home, in the app already running.
  Future<void> openCrewChatAgain(WidgetTester tester) async {
    _pushCrewChat(tester);
    await tester.pumpAndSettle();
  }

  void _pushCrewChat(WidgetTester tester) {
    final router = GoRouter.of(tester.element(find.byType(HomeScreen)));
    unawaited(router.push(AppRoutes.crewChatOn(AppRoutes.home, groupId)));
  }

  /// A friend's vote on [optionId], heard live.
  void voteLive(
    String eventId,
    String optionId,
    TestPerson person, {
    bool available = true,
  }) {
    events.putVote(eventId, optionId, person.id, available: available);
    events.announce(eventId);
  }
}

/// [label]'s choice on the card ("Going", "Maybe", "Can't go"), or on its
/// [day]th day for a date poll ("Can", "Can't").
Finder cardChoice(String label, {int day = 0}) => inChat(
  find.descendant(
    of: find.byWidgetPredicate((widget) => widget is AppChoice),
    matching: find.text(label),
  ),
).at(day);

/// The event card's answer as it shows now.
RsvpResponse? pickedAnswer(WidgetTester tester) => tester
    .widget<AppChoice<RsvpResponse>>(
      inChat(find.byType(AppChoice<RsvpResponse>)),
    )
    .picked;

/// The date poll card's [day]th day's vote as it shows now.
bool? pickedVote(WidgetTester tester, int day) => tester
    .widget<AppChoice<bool>>(inChat(find.byType(AppChoice<bool>)).at(day))
    .picked;

/// Taps [label] on the card and lets it save.
Future<void> tapCard(WidgetTester tester, String label, {int day = 0}) async {
  await tester.ensureVisible(cardChoice(label, day: day));
  await tester.pumpAndSettle();
  await tester.tap(cardChoice(label, day: day));
  await tester.pumpAndSettle();
}

/// Lets a change heard live land on the card.
Future<void> land(WidgetTester tester) async {
  await tester.pump();
  await tester.pumpAndSettle();
}
