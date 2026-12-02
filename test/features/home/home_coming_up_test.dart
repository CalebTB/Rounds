// Home in full (MvpHome, Motion 5; Sprint 5): Coming up under Up next with
// See all, cancelled events in it, and answering in the card: the three
// choices while an event waits on you, a pick that saves at once and turns
// into a chip, a save that fails and goes back, and the chip opening the
// choices again; on fake repositories through the real app.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/events_view.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/coming_up.dart';
import 'package:rounds/features/home/coming_up_card.dart';
import 'package:rounds/features/home/home_birthday_row.dart';
import 'package:rounds/features/home/up_next_card.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/router_path.dart';
import '../events/events_support.dart';
import 'home_support.dart';

/// MvpHome's events: Friendsgiving today, Sam going, as Up next; then
/// Pizza + Mario Kart, Sam going, and the Holiday party, waiting on Sam,
/// under Coming up; and a later swap that Coming up leaves to See all.
EventsWorld homeWorld() {
  final world = EventsWorld.of(sam, [sam, jordan, alex, riley]);
  world
    ..add(
      'Friendsgiving',
      central(saturday, 17),
      place: 'Jordan’s place',
      answers: {sam: RsvpResponse.going, jordan: RsvpResponse.going},
    )
    ..add(
      'Pizza + Mario Kart',
      central(december(3), 19),
      place: 'Sam’s',
      answers: {sam: RsvpResponse.going, alex: RsvpResponse.going},
    )
    ..add('Holiday party', central(december(12), 20), place: 'Marcus’s')
    ..add('Secret Santa swap', central(december(19), 18));
  return world;
}

Finder comingUpCard(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(ComingUpCard));

List<String> comingUpTitles(WidgetTester tester) => [
  for (final card in tester.widgetList<ComingUpCard>(find.byType(ComingUpCard)))
    card.summary.event.title,
];

Finder choicesIn(Finder card) =>
    find.descendant(of: card, matching: find.byType(AppChoice<RsvpResponse>));

Finder chipIn(Finder card) =>
    find.descendant(of: card, matching: find.byType(AppChip));

Future<void> pick(WidgetTester tester, Finder card, String label) async {
  await tester.tap(
    find.descendant(of: choicesIn(card), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRoboto);

  test('Coming up is the two events after Up next', () {
    expect(comingUpShown, 2);
  });

  testWidgets('Coming up lists the next two events after Up next, in '
      'order, under its heading with See all (MvpHome)', (tester) async {
    await homeWorld().pump(tester);
    expect(onHome(strings.homeComingUp), findsOneWidget);
    expect(onHome(strings.homeSeeAll), findsOneWidget);
    expect(comingUpTitles(tester), ['Pizza + Mario Kart', 'Holiday party']);
    expect(onHome('Secret Santa swap'), findsNothing);
    // "7 PM · Sam’s · 2 going", as the Events tab's card says it.
    expect(onHome('7 PM · Sam’s · 2 going'), findsOneWidget);
    // Coming up sits under Up next.
    expect(
      tester.getRect(onHome(strings.homeComingUp)).top,
      greaterThan(tester.getRect(find.byType(UpNextCard)).bottom),
    );
    // Up next keeps the screen's one coral tile.
    final tiles = tester.widgetList<DateTile>(
      find.descendant(
        of: find.byType(ComingUpCard),
        matching: find.byType(DateTile),
      ),
    );
    expect(tiles.map((tile) => tile.state), [
      DateTileState.answered,
      DateTileState.waitingOnYou,
    ]);
  });

  testWidgets('See all opens the Events tab on Upcoming', (tester) async {
    final world = homeWorld();
    await world.openEvents(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AppViewSwitch<EventsView>),
        matching: find.text(strings.eventsViewPast),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(tabBarLabel(strings.tabHome));
    await tester.pumpAndSettle();

    await tester.tap(onHome(strings.homeSeeAll));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.events);
    expect(onEvents('Secret Santa swap'), findsOneWidget);
    expect(
      tester
          .widget<AppViewSwitch<EventsView>>(
            find.byType(AppViewSwitch<EventsView>),
          )
          .picked,
      EventsView.upcoming,
    );
  });

  testWidgets('with only Up next and the next birthday more than 30 days '
      'away, there is no Coming up (Caleb, Dec 2; a birthday within the '
      'month is Coming up on its own, home_birthday_test.dart)', (
    tester,
  ) async {
    // Sam's Jan 10 is 43 days away.
    final world = EventsWorld.of(sam, [sam, jordan])
      ..add('Friendsgiving', central(saturday, 17));
    await world.pump(tester);
    expect(find.byType(UpNextCard), findsOneWidget);
    expect(onHome(strings.homeComingUp), findsNothing);
    expect(find.byType(ComingUpCard), findsNothing);
    expect(find.byType(HomeBirthdayRow), findsNothing);
  });

  testWidgets('a cancelled event after Up next shows in Coming up, struck '
      'through with its chip and no choices; one before Up next is left to '
      'the Events tab', (tester) async {
    final world = homeWorld();
    world.events
      ..addEvent(
        groupId: world.groupId,
        creatorId: jordan.id,
        title: 'Brunch',
        start: central(saturday, 10),
        cancelled: true,
      )
      ..addEvent(
        groupId: world.groupId,
        creatorId: jordan.id,
        title: 'Trivia night',
        start: central(december(1), 19),
        cancelled: true,
      );
    await world.pump(tester);

    expect(
      find.descendant(
        of: find.byType(UpNextCard),
        matching: find.text('Friendsgiving'),
      ),
      findsOneWidget,
    );
    expect(onHome('Brunch'), findsNothing);
    expect(comingUpTitles(tester), ['Trivia night', 'Pizza + Mario Kart']);
    final trivia = comingUpCard('Trivia night');
    final title = tester.widget<Text>(
      find.descendant(of: trivia, matching: find.text('Trivia night')),
    );
    expect(title.style?.decoration, TextDecoration.lineThrough);
    expect(
      tester.widget<AppChip>(chipIn(trivia)).label,
      strings.eventChipCancelled,
    );
    expect(choicesIn(trivia), findsNothing);
    expect(
      find.descendant(
        of: trivia,
        matching: find.text(strings.eventCardCancelledBy('Jordan')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('an event waiting on you shows the three choices in its card '
      'with Reply; answering saves at once and turns into a chip (Done '
      'when)', (tester) async {
    final world = homeWorld();
    await world.pump(tester);
    final party = comingUpCard('Holiday party');
    expect(choicesIn(party), findsOneWidget);
    expect(
      tester.widget<AppChoice<RsvpResponse>>(choicesIn(party)).picked,
      isNull,
    );
    expect(
      find.descendant(of: choicesIn(party), matching: find.text('Can’t')),
      findsOneWidget,
    );
    final reply = tester.widget<AppChip>(chipIn(party));
    expect((reply.label, reply.onTap), (strings.eventChipReply, null));
    // Answered cards have no choices.
    expect(choicesIn(comingUpCard('Pizza + Mario Kart')), findsNothing);

    await pick(tester, party, strings.eventRsvpMaybe);
    final saved = world.events.answered.single;
    expect(
      (saved.personId, saved.response, saved.guests),
      (sam.id, RsvpResponse.maybe, null),
    );
    expect(world.events.answersTo(saved.eventId)[sam.id], RsvpResponse.maybe);
    expect(choicesIn(party), findsNothing);
    final chip = tester.widget<AppChip>(chipIn(party));
    expect(
      (chip.label, chip.tone),
      (strings.eventChipMaybe, AppChipTone.pending),
    );
    expect(chip.onTap, isNotNull);
    expect(
      tester
          .widget<DateTile>(
            find.descendant(of: party, matching: find.byType(DateTile)),
          )
          .state,
      DateTileState.answered,
    );
    // Still on Home.
    expect(routerPath(tester), AppRoutes.home);
  });

  testWidgets('a save that fails puts the choices back and says so; Retry '
      'sends the same answer', (tester) async {
    final world = homeWorld();
    world.events.answerFailure = const EventsFailure(EventsProblem.unreachable);
    await world.pump(tester);
    final party = comingUpCard('Holiday party');
    await pick(tester, party, strings.eventRsvpGoing);

    expect(find.text(strings.eventRsvpFailed), findsOneWidget);
    expect(choicesIn(party), findsOneWidget);
    expect(
      tester.widget<AppChoice<RsvpResponse>>(choicesIn(party)).picked,
      isNull,
    );
    expect(tester.widget<AppChip>(chipIn(party)).label, strings.eventChipReply);

    world.events.answerFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(world.events.answered.last.response, RsvpResponse.going);
    expect(choicesIn(party), findsNothing);
    expect(tester.widget<AppChip>(chipIn(party)).label, strings.eventChipGoing);
  });

  testWidgets('tapping the chip opens the choices again, on your answer; a '
      'new pick saves and folds them; tapping the chip again folds them', (
    tester,
  ) async {
    final world = homeWorld();
    await world.pump(tester);
    final pizza = comingUpCard('Pizza + Mario Kart');
    expect(choicesIn(pizza), findsNothing);

    await tester.tap(chipIn(pizza));
    await tester.pumpAndSettle();
    expect(choicesIn(pizza), findsOneWidget);
    expect(
      tester.widget<AppChoice<RsvpResponse>>(choicesIn(pizza)).picked,
      RsvpResponse.going,
    );
    // The chip didn't open the event.
    expect(routerPath(tester), AppRoutes.home);

    await pick(tester, pizza, 'Can’t');
    expect(world.events.answered.single.response, RsvpResponse.no);
    expect(choicesIn(pizza), findsNothing);
    expect(
      tester.widget<AppChip>(chipIn(pizza)).label,
      strings.eventChipCantGo,
    );

    await tester.tap(chipIn(pizza));
    await tester.pumpAndSettle();
    expect(choicesIn(pizza), findsOneWidget);
    await tester.tap(chipIn(pizza));
    await tester.pumpAndSettle();
    expect(choicesIn(pizza), findsNothing);
    expect(world.events.answered, hasLength(1));
  });

  testWidgets('Up next waiting on you is answered in its card too', (
    tester,
  ) async {
    final world = EventsWorld.of(sam, [sam, jordan])
      ..add(
        'Friendsgiving',
        central(saturday, 17),
        answers: {jordan: RsvpResponse.going},
      );
    await world.pump(tester);
    final upNext = find.byType(UpNextCard);
    await pick(tester, upNext, strings.eventRsvpGoing);
    expect(world.events.answered.single.response, RsvpResponse.going);
    expect(choicesIn(upNext), findsNothing);
    final chip = tester.widget<AppChip>(chipIn(upNext));
    expect((chip.label, chip.showCheck), (strings.eventChipGoing, true));
    // The list read again: Sam counts among those going.
    expect(
      find.descendant(of: upNext, matching: find.text('2 going')),
      findsOneWidget,
    );
  });

  testWidgets('a card is heard as one button that opens the event, its '
      'answer among its words, with Change your RSVP as its action', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await homeWorld().pump(tester);
    final node = tester.getSemantics(
      find.descendant(
        of: comingUpCard('Pizza + Mario Kart'),
        matching: find.byType(MergeSemantics),
      ),
    );
    final data = node.getSemanticsData();
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.label, contains('Pizza + Mario Kart'));
    expect(data.label, contains(strings.eventChipGoing));
    expect(
      data.customSemanticsActionIds,
      isNotEmpty,
      reason: strings.homeChangeRsvp,
    );
    semantics.dispose();
  });

  testWidgets('with Reduce Motion on, the choices fade out in place: no '
      'room closes while they fade', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await homeWorld().pump(tester);
    final party = comingUpCard('Holiday party');
    final before = tester.getRect(party).height;
    await tester.tap(
      find.descendant(
        of: choicesIn(party),
        matching: find.text(strings.eventRsvpMaybe),
      ),
    );
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(tester.getRect(party).height, before);
    final fade = tester.widget<Opacity>(
      find.ancestor(of: choicesIn(party), matching: find.byType(Opacity)).first,
    );
    expect(fade.opacity, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(choicesIn(party), findsNothing);
    expect(tester.getRect(party).height, lessThan(before));
  });
}
