// Birthday piece 1 · The card (the join): Casey's birthday plan in The
// Usuals as Sam, a friend, sees it before, on and after the day, and the
// card as Casey gets it on the day. The boards' Priya is Casey here, born
// Tuesday, Dec 15, as in the boards' world; the boards' "You" is Sam. The
// boards' Dana, Marcus and Tess are Riley, Morgan and Taylor, as the
// fakes have only the seven test people. Six friends can sign, so the
// counts are of six where the boards count seven.
//
// From bday-3 the plan has Jordan's gift chip-in, as the boards do
// (V2BdayPlan's Gift chip-in row): the boards' Sam is Alex here, as Sam
// is "You" and hasn't chipped in.
//
// The two push boards (V2BdayPush, V2BdayPushMore) draw the phone's own
// lock screen, which a test can't draw; they keep their mocks
// (docs/board-shots.md).
import 'package:flutter/widgets.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/card/birthday_card_page.dart';
import 'package:rounds/features/birthday/chip_in/data/chip_in_repository.dart';
import 'package:rounds/features/birthday/plan/group_card_row.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/you/you_profile.dart';

import '../features/chat/chat_test_kit.dart' show ChatWorld;
import '../features/chat/crew_chat_kit.dart';
import '../features/crew/crew_test_kit.dart' show openCrew, rowFor;
import '../features/you/you_test_kit.dart' show openYouFromHome;
import '../support/app_harness.dart';
import '../support/fake_chip_in_repository.dart' show jordanPayLinks;
import '../support/fake_time_zone.dart';
import '../support/fake_wishlist_repository.dart';
import '../support/fake_you_repository.dart';
import 'board_shot.dart';
import 'board_world.dart';

/// Casey's birthday, the boards' Tuesday, Dec 15, 2026.
const _birthday = CalendarDay(2026, 12, 15);

/// [hour]:[minute] Central on Dec [day], 2026.
DateTime _dec(int day, [int hour = 0, int minute = 0]) => FakeTimeZone.central
    .momentAt(CalendarDay(2026, 12, day), ClockTime(hour, minute));

BirthdayNote _note(TestPerson author, String words, int day, int hour) =>
    BirthdayNote(
      authorId: author.id,
      authorName: author.firstName,
      words: words,
      writtenAt: _dec(day, hour),
    );

/// The notes before Sam signs, oldest first (V2BdayCard).
final _notesSoFar = [
  _note(jordan, 'Happy birthday, C. Cake’s on us.', 1, 9),
  _note(alex, 'Another lap around the sun!', 1, 12),
  _note(riley, 'Have the best day.', 2, 18),
  _note(morgan, 'To the best trivia partner.', 3, 20),
];

/// Sam's note (V2BdayCardSigned).
final _samsNote = _note(sam, 'Happy birthday! Next round’s on me.', 5, 21);

/// Every note on the card as it went out, oldest first (V2BdayCardOpen).
final _cardNotes = [
  ..._notesSoFar,
  _samsNote,
  _note(taylor, 'So glad you’re in this crew.', 14, 22),
];

/// Casey's plan in [world]'s group, as Sam sees it.
BirthdayPlan _plan(
  BoardWorld world, {
  int signed = 4,
  bool youSigned = false,
  bool sent = false,
  bool opened = false,
}) => BirthdayPlan(
  id: 'plan-casey',
  groupId: world.groupId,
  personId: casey.id,
  personName: casey.firstName,
  birthday: _birthday,
  opensAt: _dec(1),
  sendsAt: _dec(15),
  closesAt: _dec(22),
  signedCount: signed,
  groupSize: 6,
  youSigned: youSigned,
  yourNote: youSigned ? _samsNote.words : null,
  sentAt: sent ? _dec(15) : null,
  openedAt: opened ? _dec(15, 9, 14) : null,
);

/// Casey's card from The Usuals, sent at midnight on the day.
BirthdayCard _card(BoardWorld world, {bool opened = false}) => BirthdayCard(
  planId: 'plan-casey',
  groupId: world.groupId,
  groupName: 'The Usuals',
  birthday: _birthday,
  notes: _cardNotes,
  openedAt: opened ? _dec(15, 9, 14) : null,
);

/// Sam's world at noon on Dec [day], Casey's plan in it as [plan] says,
/// with [home] on Home.
BoardWorld _samsWorld(
  int day,
  BirthdayPlan Function(BoardWorld world) plan, {
  HomeBirthday Function(BirthdayPlan plan)? home,
  List<BirthdayNote> notes = const [],
}) {
  final world = BoardWorld()..clock.current = _dec(day, 12);
  final it = plan(world);
  world.birthdays.plans[it.id] = it;
  world.birthdays.notesOf[it.id] = [...notes];
  world.birthdays.home[world.groupId] = [?home?.call(it)];
  _caseysWishes(world, planId: it.id);
  _caseysChipIn(world, planId: it.id);
  return world;
}

/// Jordan's gift chip-in on [planId] (bday-3, V2BdayChipIn): the Stand
/// mixer from Casey's wishlist, $140 of $220 from five, Sam not in. The
/// boards' Sam, Marcus, Dana and Tess are Alex, Morgan, Riley and Taylor.
void _caseysChipIn(BoardWorld world, {required String planId}) {
  ChipInShare share(TestPerson person, int cents, int hour) => ChipInShare(
    personId: person.id,
    name: person.firstName,
    amountCents: cents,
    paidAt: _dec(1, hour),
  );
  world.chipIns.chipIns[planId] = ChipIn(
    id: 'chip-in-$planId',
    planId: planId,
    organiserId: jordan.id,
    organiserName: jordan.firstName,
    gift: 'Stand mixer',
    link: 'https://example.com/stand-mixer',
    targetCents: 22000,
    payLinks: jordanPayLinks,
    shares: [
      share(jordan, 4000, 8),
      share(alex, 3000, 9),
      share(morgan, 3000, 10),
      share(riley, 2000, 10),
      share(taylor, 2000, 11),
    ],
    youOrganise: false,
  );
  world.wishlists.chipInLinks[planId] = 'https://example.com/stand-mixer';
}

/// Casey's wishlist (the boards' Priya's, bday-2), and on [planId] the
/// Cookbook claimed by Morgan (the boards' Marcus) and the Film camera by
/// Sam, so the plan's Wishlist row reads "5 things · 2 taken".
void _caseysWishes(BoardWorld world, {required String planId}) {
  final wishes = world.wishlists;
  wishes.lists[casey.id] = [...priyaWishes];
  wishes.planPeople[planId] = casey.id;
  wishes.claims[(planId, BdayWishes.cookbook)] = morgan.id;
  wishes.claims[(planId, BdayWishes.filmCamera)] = sam.id;
}

/// Two weeks out: the plan open, four of six signed, Sam not yet; Casey's
/// wishlist on it.
BoardWorld caseysPlanTwoWeeksOut() => _samsWorld(1, _plan, home: HeadsUp.new);

/// Sam's world on the Crew tab.
Future<void> _crew(WidgetTester tester, BoardWorld world) async {
  await world.pump(tester);
  await openCrew(tester);
}

/// Casey's profile, from the Crew tab's member list.
Future<void> _casey(WidgetTester tester, BoardWorld world) async {
  await _crew(tester, world);
  await tester.ensureVisible(rowFor('Casey'));
  await tester.pumpAndSettle();
  await tester.tap(rowFor('Casey'));
  await tester.pumpAndSettle();
}

/// Taps the first [label] that can be tapped, brought into view.
Future<void> tapShown(WidgetTester tester, String label) async {
  final target = find.text(label).hitTestable().first;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// From Home: Open the birthday plan, then its Group card row.
Future<void> _sign(WidgetTester tester, BoardWorld world) async {
  await world.pump(tester);
  await tapShown(tester, strings.birthdayOpenPlan);
  await tester.tap(find.byType(GroupCardRow));
  await tester.pumpAndSettle();
}

/// Casey signed in at noon on Dec [day], her own profile born Dec 15,
/// as the crew has her.
BoardWorld _caseysWorld(int day) {
  final world = BoardWorld(me: casey)..clock.current = _dec(day, 12);
  world.you = FakeYouRepository(caller: () => world.auth.current?.id)
    ..put(
      casey.id,
      YouProfile(firstName: casey.firstName, birthMonth: 12, birthDay: 15),
    );
  // Her own wishlist (V2BdayYouCards draws the boards' three).
  world.wishlists.lists[casey.id] = [...calebWishes];
  return world;
}

/// Casey signed in at noon on her birthday, her card sent: a plain start
/// brings the envelope up over Home.
Future<void> _envelope(WidgetTester tester) async {
  final world = _caseysWorld(15);
  final card = _card(world);
  world.birthdays.today[casey.id] = [card];
  world.birthdays.cards[casey.id] = [card];
  world.birthdays.home[world.groupId] = [YourCard(card)];
  await world.pump(tester);
}

/// The card opened from the envelope.
Future<void> _cardOpen(WidgetTester tester) async {
  await _envelope(tester);
  await tapShown(tester, strings.birthdayEnvelopeOpen);
}

/// Casey's crew chat on her birthday: the line at 9, then her friends.
Future<void> _crewChatDay(WidgetTester tester) async {
  final world = ChatWorld(casey);
  world.clock.current = _dec(15, 9, 20);
  world.chat.addLine(
    world.crewChatKey,
    ChatLineBirthdayToday(personId: casey.id, personName: casey.firstName),
    sentAt: _dec(15, 9),
  );
  world.sayInCrew(jordan, 'Happy birthday, C!', _dec(15, 9, 2));
  world.sayInCrew(sam, 'HBD! Cake at Morgan’s Saturday.', _dec(15, 9, 5));
  world.sayInCrew(
    taylor,
    'Happy birthday! Hope it’s a good one.',
    _dec(15, 9, 11),
  );
  world.sayInCrew(
    casey,
    'Thank you, everyone! I loved the card.',
    _dec(15, 9, 18),
  );
  world.chat.readAt[world.crewChatKey] = _dec(15, 9, 18);
  await world.openCrewChat(tester);
}

/// Casey's profile two days after, with her two cards.
Future<void> _youCards(WidgetTester tester) async {
  final world = _caseysWorld(17);
  world.birthdays.cards[casey.id] = [
    _card(world, opened: true),
    BirthdayCard(
      planId: 'plan-casey-climbers',
      groupId: 'climbers',
      groupName: 'Climbing crew',
      birthday: _birthday,
      notes: _cardNotes.take(4).toList(),
      openedAt: _dec(15, 9, 30),
    ),
  ];
  await world.pump(tester);
  await openYouFromHome(tester);
}

final bday1Shots = [
  BoardShot(
    board: 'V2BdayCrew',
    dark: 'DarkV2BdayCrew',
    open: (tester) => _crew(tester, caseysPlanTwoWeeksOut()),
  ),
  BoardShot(
    board: 'V2BdayMember',
    dark: 'DarkV2BdayMember',
    open: (tester) => _casey(tester, caseysPlanTwoWeeksOut()),
  ),
  BoardShot(
    board: 'V2BdayHome',
    dark: 'DarkV2BdayHome',
    open: (tester) => caseysPlanTwoWeeksOut().pump(tester),
  ),
  BoardShot(
    board: 'V2BdayPlan',
    dark: 'DarkV2BdayPlan',
    open: (tester) async {
      await caseysPlanTwoWeeksOut().pump(tester);
      await tapShown(tester, strings.birthdayOpenPlan);
    },
  ),
  BoardShot(
    board: 'V2BdayCard',
    dark: 'DarkV2BdayCard',
    open: (tester) => _sign(
      tester,
      _samsWorld(5, _plan, home: HeadsUp.new, notes: _notesSoFar),
    ),
  ),
  BoardShot(
    board: 'V2BdayCardSigned',
    dark: 'DarkV2BdayCardSigned',
    open: (tester) => _sign(
      tester,
      _samsWorld(
        5,
        (world) => _plan(world, signed: 5, youSigned: true),
        home: HeadsUp.new,
        notes: [..._notesSoFar, _samsNote],
      ),
    ),
  ),
  BoardShot(
    board: 'V2BdayHomeLast',
    dark: 'DarkV2BdayHomeLast',
    open: (tester) => _samsWorld(
      14,
      (world) => _plan(world, signed: 5),
      home: (plan) => LastCall(
        plan,
        signers: [
          for (final person in [jordan, alex, riley, morgan, taylor])
            (id: person.id, name: person.firstName),
        ],
      ),
    ).pump(tester),
  ),
  BoardShot(
    board: 'V2BdayEnvelope',
    dark: 'DarkV2BdayEnvelope',
    open: _envelope,
    displayFont: true,
  ),
  BoardShot(
    board: 'V2BdayHomeDay',
    dark: 'DarkV2BdayHomeDay',
    open: (tester) async {
      await _envelope(tester);
      await tapShown(tester, strings.birthdayEnvelopeLater);
    },
  ),
  BoardShot(
    board: 'V2BdayCardOpen',
    dark: 'DarkV2BdayCardOpen',
    open: _cardOpen,
    displayFont: true,
  ),
  BoardShot(
    board: 'V2BdayCardThanks',
    dark: 'DarkV2BdayCardThanks',
    open: (tester) async {
      await _cardOpen(tester);
      final thanks = find.text(strings.birthdayCardSayThanks);
      await tester.scrollUntilVisible(
        thanks,
        200,
        scrollable: find
            .descendant(
              of: find.byType(BirthdayCardPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
    },
    displayFont: true,
  ),
  BoardShot(
    board: 'V2BdayCrewChatDay',
    dark: 'DarkV2BdayCrewChatDay',
    open: _crewChatDay,
  ),
  BoardShot(
    board: 'V2BdayHomeToday',
    dark: 'DarkV2BdayHomeToday',
    open: (tester) => _samsWorld(
      15,
      (world) =>
          _plan(world, signed: 6, youSigned: true, sent: true, opened: true),
      home: FriendToday.new,
    ).pump(tester),
  ),
  BoardShot(
    board: 'V2BdayYouCards',
    dark: 'DarkV2BdayYouCards',
    open: _youCards,
  ),
  BoardShot(
    board: 'V2BdayPlanAfter',
    dark: 'DarkV2BdayPlanAfter',
    open: (tester) async {
      final world = _samsWorld(
        17,
        (world) =>
            _plan(world, signed: 6, youSigned: true, sent: true, opened: true),
      );
      await _casey(tester, world);
      await tapShown(tester, strings.birthdayOpenPlan);
    },
  ),
];
