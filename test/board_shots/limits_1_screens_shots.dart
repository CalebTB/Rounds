// limits-1 · Part C, the other limits: New poll with eight and with twelve
// choices and a poll of twelve in the chat, folded and open; your wishlist
// past ten links, folded, open and after Rounds+ ended; Find a date with
// five days in a free group and ten with Rounds+, its poll as a friend
// votes and as its host picks, and Everyone's answers sliding; and the
// crew chat that keeps its messages, and the two grey lines of a group
// whose Rounds+ ended.
//
// The boards' Priya is Morgan here, as the fakes have only the seven test
// people. The "Large" boards are at the largest text size.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/group_limits.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/button/fold_line.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat_poll/chat_poll_sheet.dart';
import 'package:rounds/features/money/pay_links.dart';
import 'package:rounds/features/poll_answers/answers_cells.dart';
import 'package:rounds/features/poll_answers/answers_grid.dart';
import 'package:rounds/features/poll_form/offered_days.dart';

import '../features/birthday/wishlist/wishlist_kit.dart' show manyWishes;
import '../features/chat/chat_test_kit.dart' show ChatWorld, central;
import '../features/chat/crew_chat_kit.dart';
import '../features/chat_poll/chat_poll_kit.dart'
    show fillPoll, openNewPoll, twelvePies, whichPie;
import '../features/event_form/event_form_support.dart'
    show addressField, nameField, placeField, tapShown, timeRow, type;
import '../features/poll/poll_test_kit.dart' show PollWorld, openEvent;
import '../features/poll_form/poll_form_support.dart' show addTile, openPoll;
import '../features/you/you_test_kit.dart' show openYouFromHome;
import '../support/app_harness.dart';
import '../support/fake_group_limits_repository.dart';
import '../support/wheels.dart';
import 'board_shot.dart';
import 'board_world.dart';
import 'sprint_02_events_shots.dart' show still;

// --- Polls in the chat ---

/// Friendsgiving's chat at ten to one on Nov 28 as Sam reads it, in a
/// group with Rounds+: Morgan's green beans and, with [pie], Sam's own
/// "I've got pie".
({ChatWorld world, String id}) _pieThread({bool pie = false}) {
  final world = ChatWorld(sam);
  world.groupLimits.limits = fakePlusGroupLimits;
  world.clock.current = central(11, 28, 12, 51);
  final id = world.friendsgiving();
  world.say(id, morgan, 'anyone doing green beans?', central(11, 28, 12, 40));
  if (pie) {
    world.say(id, sam, 'I’ve got pie. Vote below', central(11, 28, 12, 49));
  }
  world.chat.readAt[id] = central(11, 28, 12, 50);
  return (world: world, id: id);
}

/// New poll over that chat with [count] of the twelve pies typed in, at
/// [textScale] times the text size.
Future<void> _askPies(
  WidgetTester tester,
  int count, {
  double textScale = 1,
}) async {
  final (:world, :id) = _pieThread();
  await world.open(tester, id, textScale: textScale);
  await openNewPoll(tester);
  await fillPoll(tester, whichPie, twelvePies.take(count).toList());
  await still(tester);
  // The boards draw the choices scrolled to their end.
  final choices = tester.state<ScrollableState>(
    find
        .descendant(
          of: find.byType(ChatPollSheet),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  choices.position.jumpTo(choices.position.maxScrollExtent);
  await tester.pumpAndSettle();
}

/// Sam's "Which pie?" of twelve in that chat, five of seven voted, at
/// [textScale] times the text size.
Future<void> _twelvePies(WidgetTester tester, {double textScale = 1}) async {
  final (:world, :id) = _pieThread(pie: true);
  world.chatPolls.add(
    room: ChatRoom.event(id),
    askerId: sam.id,
    question: whichPie,
    choices: twelvePies,
    sentAt: central(11, 28, 12, 50),
    id: 'p1',
    voted: {
      'Pumpkin': [jordan.id, riley.id],
      'Pecan': [alex.id],
      'Cherry': [casey.id],
      'Chocolate cream': [morgan.id],
    },
  );
  world.chat.readAt[id] = central(11, 28, 12, 50);
  await world.open(tester, id, textScale: textScale);
}

// --- Your wishlist ---

/// Sam's profile, his wishlist of 22 links in view, in a group whose
/// limits are [limits].
Future<void> _longWishlist(WidgetTester tester, GroupLimits limits) async {
  final world = BoardWorld(moreGroups: true);
  world.groupLimits.limits = limits;
  world.money.putPayLinks(sam.id, const PayLinks(venmo: 'sam', cashApp: 'sam'));
  world.wishlists.lists[sam.id] = manyWishes();
  await world.pump(tester, withGroups: true);
  await openYouFromHome(tester);
  await _wishlistInView(tester);
}

/// Scrolls the profile so the wishlist's last line sits at the bottom.
Future<void> _wishlistInView(WidgetTester tester) async {
  await Scrollable.ensureVisible(
    tester.element(find.text(strings.wishlistYoursFootnote)),
    alignment: 1,
  );
  await tester.pumpAndSettle();
}

/// A group whose Rounds+ ended.
final _lapsed = fakeLapsedGroupLimits(
  lockedBefore: DateTime.utc(2025, 11, 28, 13),
  clearsAt: DateTime.utc(2027, 1, 14, 9),
);

// --- Find a date ---

const _fiveDays = ['4', null, null, '11', null];
const _tenDays = ['4', null, null, '11', null, null, '18', null, null, '27'];

/// Start a poll over the Events tab in a group with [limits], filled in as
/// Game night at Sam's at 7 PM with [days] of December offered (null for
/// the day after the last), at [textScale] times the text size.
Future<void> _findADate(
  WidgetTester tester, {
  required GroupLimits limits,
  required List<String?> days,
  double textScale = 1,
}) async {
  final world = BoardWorld(events: false, money: false);
  world.groupLimits.limits = limits;
  await world.pump(tester, textScale: textScale);
  await openPoll(tester, tab: AppRoutes.events);
  await type(tester, nameField, 'Game night');
  for (final day in days) {
    await tapShown(tester, addTile);
    if (day != null) {
      await turnTo(tester, strings.wheelMonthLabel, 'December');
      await turnTo(tester, strings.wheelDayLabel, day);
    }
    await tester.tap(find.text(strings.monthPickerDone));
    await tester.pumpAndSettle();
  }
  await tapShown(tester, timeRow);
  await turnTo(tester, strings.wheelHourLabel, '7');
  await tester.tap(find.bySemanticsLabel(strings.wheelNextField));
  await tester.pumpAndSettle();
  await type(tester, placeField, 'Sam’s');
  await type(tester, addressField, '88 Orchard Lane, Springfield');
  await tester.tap(find.text(strings.eventFormWhereDone));
  await tester.pumpAndSettle();
  await still(tester);
  // The days, which the boards are about, from the form's top.
  await Scrollable.ensureVisible(
    tester.element(find.byType(OfferedDays)),
    alignment: textScale == 1 ? 0.5 : 0,
  );
  await tester.pumpAndSettle();
}

/// A day in December 2026.
CalendarDay _december(int day) => CalendarDay(2026, 12, day);

/// Sam's Game night over ten days, seen by [me]: everyone but Alex has
/// answered, and 4, 5, 3, 3, 4, 2, 1, 3, 2 and 0 can.
({PollWorld world, String id}) _tenDayGameNight(TestPerson me) {
  const t = true;
  const f = false;
  final world = PollWorld(me);
  final id = world.gameNight(
    days: [
      for (final day in [4, 5, 6, 11, 12, 13, 18, 19, 20, 27]) _december(day),
    ],
  );
  world.votes(id, {
    sam: [t, t, t, f, f, f, f, f, f, f],
    jordan: [t, t, f, t, t, t, f, t, f, f],
    riley: [f, t, t, f, t, f, t, f, t, f],
    casey: [t, t, f, t, t, f, f, t, f, f],
    morgan: [t, f, t, f, f, t, f, f, t, f],
    taylor: [f, t, f, t, t, f, f, t, f, f],
  });
  return (world: world, id: id);
}

/// Game night's page in Events as [me] sees it, at [textScale] times the
/// text size.
Future<void> _tenDayPoll(
  WidgetTester tester,
  TestPerson me, {
  double textScale = 1,
}) async {
  final (:world, :id) = _tenDayGameNight(me);
  await world.pump(tester, textScale: textScale);
  await openEvent(tester, id);
}

/// Everyone's answers over ten days, seen by Sam, at [textScale] times
/// the text size.
Future<void> _tenDayAnswers(WidgetTester tester, {double textScale = 1}) async {
  final (:world, :id) = _tenDayGameNight(sam);
  await world.pump(tester, textScale: textScale);
  GoRouter.of(
    tester.element(find.byType(AppTabBar)),
  ).go(AppRoutes.answersOn(AppRoutes.events, id));
  await tester.pumpAndSettle();
}

// --- The crew chat ---

/// The Usuals' crew chat as Taylor reads it at a quarter to one: Casey,
/// Alex and Taylor on Tuesday, Taylor's offer loved by three; today
/// Riley, Morgan and Jordan, Morgan's answer liked by two. All read.
ChatWorld _crewThread() {
  final world = ChatWorld(taylor);
  world.clock.current = central(11, 28, 12, 45);
  world.sayInCrew(
    casey,
    'Anyone watching the game Sunday?',
    central(11, 24, 19, 14),
  );
  world.sayInCrew(alex, 'Only if there are wings.', central(11, 24, 19, 20));
  final host = world.sayInCrew(
    taylor,
    'I’ll host if people want.',
    central(11, 24, 19, 31),
  );
  world.sayInCrew(
    riley,
    'Lake day before it gets cold?',
    central(11, 28, 12, 22),
  );
  final inForThat = world.sayInCrew(
    morgan,
    'I’m in for that.',
    central(11, 28, 12, 40),
  );
  world.sayInCrew(jordan, 'I’ll bring the pie.', central(11, 28, 12, 41));
  for (final person in [sam, alex, jordan]) {
    world.chat.addReaction(host.id, person.id, ChatReaction.love);
  }
  for (final person in [casey, riley]) {
    world.chat.addReaction(inForThat.id, person.id, ChatReaction.like);
  }
  world.chat.readAt[world.crewChatKey] = central(11, 28, 12, 41);
  return world;
}

/// A moment in Central in 2025.
DateTime _lastYear(int month, int day, int hour, int minute) =>
    central(month, day, hour, minute).subtract(const Duration(days: 365));

/// The Usuals' crew chat as Sam reads it a year after Friendsgiving's
/// leftovers, their Rounds+ ended: what was sent before seven that
/// morning is locked, and goes on Thursday, Jan 14.
ChatWorld _lockedThread() {
  final world = ChatWorld(sam);
  world.clock.current = central(11, 28, 12, 45);
  world.groupLimits.limits = fakeLapsedGroupLimits(
    lockedBefore: _lastYear(11, 28, 7, 0),
    clearsAt: DateTime.utc(2027, 1, 14, 9),
  );
  world.sayInCrew(
    jordan,
    'Leftovers at mine tonight.',
    _lastYear(11, 28, 8, 2),
  );
  world.sayInCrew(taylor, 'Is there pie left?', _lastYear(11, 28, 8, 15));
  final pecan = world.sayInCrew(
    sam,
    'Half a pecan. First come first served.',
    _lastYear(11, 28, 8, 20),
  );
  world.sayInCrew(morgan, 'On my way.', _lastYear(11, 28, 8, 21));
  world.sayInCrew(
    alex,
    'Who’s got the folding table?',
    _lastYear(11, 30, 18, 10),
  );
  final garage = world.sayInCrew(
    casey,
    'Me. It’s in the garage.',
    _lastYear(11, 30, 18, 32),
  );
  for (final person in [jordan, alex, riley, casey, morgan]) {
    world.chat.addReaction(pecan.id, person.id, ChatReaction.haha);
  }
  world.chat.readAt[world.crewChatKey] = garage.sentAt;
  return world;
}

/// The Usuals' crew chat as Sam reads it on New Year's Eve, 14 days
/// before their locked messages go: the warning the server wrote that
/// morning, between last night's plans and today's. The board draws the
/// thread's newest end, so the line where the locked messages start, far
/// above in a real chat, is left out here.
ChatWorld _clearingThread() {
  final world = ChatWorld(sam);
  world.clock.current = central(12, 31, 10, 6);
  world.sayInCrew(
    riley,
    'New Year’s at mine. Doors at 8.',
    central(12, 30, 21, 12),
  );
  final speaker = world.sayInCrew(
    jordan,
    'Bringing the speaker.',
    central(12, 30, 21, 14),
  );
  world.chat.addLine(
    world.crewChatKey,
    ChatLineClearing(clearsAt: DateTime.utc(2027, 1, 14, 9)),
    sentAt: central(12, 31, 3),
  );
  world.sayInCrew(alex, 'Do we need ice?', central(12, 31, 10, 3));
  final bags = world.sayInCrew(sam, 'Two bags.', central(12, 31, 10, 5));
  for (final person in [sam, alex, riley, casey]) {
    world.chat.addReaction(speaker.id, person.id, ChatReaction.like);
  }
  world.chat.readAt[world.crewChatKey] = bags.sentAt;
  return world;
}

final limits1ScreensShots = [
  BoardShot(
    board: 'V2PollAskEight',
    dark: 'DarkV2PollAskEight',
    open: (tester) => _askPies(tester, 8),
  ),
  BoardShot(
    board: 'V2PollAskTwelve',
    dark: 'DarkV2PollAskTwelve',
    open: (tester) => _askPies(tester, 12),
  ),
  BoardShot(
    board: 'V2PollAskTwelveLarge',
    dark: 'DarkV2PollAskTwelveLarge',
    open: (tester) => _askPies(tester, 12, textScale: largestTextScale),
  ),
  BoardShot(
    board: 'V2PollCardTwelve',
    dark: 'DarkV2PollCardTwelve',
    open: _twelvePies,
  ),
  BoardShot(
    board: 'V2PollCardTwelveOpen',
    dark: 'DarkV2PollCardTwelveOpen',
    open: (tester) async {
      await _twelvePies(tester);
      await tester.tap(find.byType(FoldLine));
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2PollCardTwelveLarge',
    dark: 'DarkV2PollCardTwelveLarge',
    open: (tester) => _twelvePies(tester, textScale: largestTextScale),
  ),
  BoardShot(
    board: 'V2CrewChatKept',
    dark: 'DarkV2CrewChatKept',
    open: (tester) {
      final world = _crewThread();
      world.groupLimits.limits = fakePlusGroupLimits;
      return world.openCrewChat(tester);
    },
  ),
  BoardShot(
    board: 'V2CrewChatKeptEmpty',
    dark: 'DarkV2CrewChatKeptEmpty',
    open: (tester) {
      // The board draws the faces at rest, where Reduce Motion keeps them.
      reduceMotion(tester);
      final world = ChatWorld(taylor);
      world.groupLimits.limits = fakePlusGroupLimits;
      return world.openCrewChat(tester);
    },
  ),
  BoardShot(
    board: 'V2CrewChatLocked',
    dark: 'DarkV2CrewChatLocked',
    open: (tester) => _lockedThread().openCrewChat(tester),
  ),
  BoardShot(
    board: 'V2CrewChatClearing',
    dark: 'DarkV2CrewChatClearing',
    open: (tester) => _clearingThread().openCrewChat(tester),
  ),
  BoardShot(
    board: 'V2WishMany',
    dark: 'DarkV2WishMany',
    open: (tester) => _longWishlist(tester, fakePlusGroupLimits),
  ),
  BoardShot(
    board: 'V2WishManyOpen',
    dark: 'DarkV2WishManyOpen',
    open: (tester) async {
      await _longWishlist(tester, fakePlusGroupLimits);
      await tester.tap(find.byType(FoldLine));
      await tester.pumpAndSettle();
      await _wishlistInView(tester);
    },
  ),
  BoardShot(
    board: 'V2WishLapsed',
    dark: 'DarkV2WishLapsed',
    open: (tester) => _longWishlist(tester, _lapsed),
  ),
  BoardShot(
    board: 'V2DaysFull',
    dark: 'DarkV2DaysFull',
    open: (tester) =>
        _findADate(tester, limits: fakeFreeGroupLimits, days: _fiveDays),
  ),
  BoardShot(
    board: 'V2DaysTen',
    dark: 'DarkV2DaysTen',
    open: (tester) =>
        _findADate(tester, limits: fakePlusGroupLimits, days: _tenDays),
  ),
  BoardShot(
    board: 'V2DaysTenLarge',
    dark: 'DarkV2DaysTenLarge',
    open: (tester) => _findADate(
      tester,
      limits: fakePlusGroupLimits,
      days: _tenDays,
      textScale: largestTextScale,
    ),
  ),
  BoardShot(
    board: 'V2DaysTenVote',
    dark: 'DarkV2DaysTenVote',
    open: (tester) => _tenDayPoll(tester, jordan),
  ),
  BoardShot(
    board: 'V2DaysTenVoteLarge',
    dark: 'DarkV2DaysTenVoteLarge',
    open: (tester) async {
      await _tenDayPoll(tester, jordan, textScale: largestTextScale);
      // The board starts at the days.
      await tester.dragUntilVisible(
        find.text(strings.pollVoteHeading),
        find.byType(Scrollable).first,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2DaysTenPick',
    dark: 'DarkV2DaysTenPick',
    open: (tester) => _tenDayPoll(tester, sam),
  ),
  BoardShot(
    board: 'V2DaysTenGrid',
    dark: 'DarkV2DaysTenGrid',
    open: _tenDayAnswers,
  ),
  BoardShot(
    board: 'V2DaysTenGridEnd',
    dark: 'DarkV2DaysTenGridEnd',
    open: (tester) async {
      await _tenDayAnswers(tester);
      await tester.drag(
        find.byType(AnswersDayTile).first,
        const Offset(-2000, 0),
      );
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2DaysTenGridLarge',
    dark: 'DarkV2DaysTenGridLarge',
    open: (tester) async {
      await _tenDayAnswers(tester, textScale: largestTextScale);
      // The board starts at the grid.
      await Scrollable.ensureVisible(tester.element(find.byType(AnswersGrid)));
      await tester.pumpAndSettle();
    },
  ),
];
