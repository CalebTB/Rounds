// A date poll's card on the Events tab (MvpEvents' Game night; Sprint 7,
// decision 2): at the top of Upcoming, under This week, with the "?" tile
// under its first day's month, "Picking a day · 3 to choose from", and
// Vote until you have voted; never the coral Up next. Once its host picks
// the day, the next load crossfades the card to the event's (Motion 22's
// build notes), the same with Reduce Motion on.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_card.dart';
import 'package:rounds/features/events/event_card_opener.dart';
import 'package:rounds/features/events/events_providers.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/events/poll_card_body.dart';
import 'package:rounds/features/events/poll_date_tile.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import '../home/home_support.dart';
import 'events_support.dart';

/// Sam's Game night, offering [days] (Dec 4, 5 and 11 unless said) at
/// 7 PM in Central. Sam is Can on each (decision 1).
String addGameNight(EventsWorld world, {List<CalendarDay>? days}) =>
    world.events.addPoll(
      groupId: world.groupId,
      creatorId: sam.id,
      title: 'Game night',
      days: days ?? [december(4), december(5), december(11)],
      time: const ClockTime(19, 0),
      dayZone: FakeTimeZone.central,
    );

Finder pollCard(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(EventCard));

/// [finder] on the Events tab only, not on Home's cards kept under it.
Finder onTab(Finder finder) =>
    find.descendant(of: find.byType(EventsScreen), matching: finder);

Finder inCard(Finder card, Finder finder) =>
    find.descendant(of: card, matching: finder);

/// Pulls the Events tab down to load again, and lets it settle.
Future<void> pullDown(WidgetTester tester) async {
  await tester.fling(find.byType(Scrollable).first, const Offset(0, 500), 1000);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the poll leads This week, above the events with a day, '
      'with the "?" tile, "Picking a day · 3 to choose from" and Vote', (
    tester,
  ) async {
    final world = EventsWorld.of(jordan, [sam, jordan, alex, riley]);
    world.add('Friendsgiving', central(saturday, 17));
    world.add('Holiday party', central(december(12), 20));
    addGameNight(world);
    await world.openEvents(tester);

    expect(cardTitles(tester), [
      'Game night',
      'Friendsgiving',
      'Holiday party',
    ]);
    final card = pollCard('Game night');
    expect(inCard(card, find.byType(PollCardBody)), findsOneWidget);
    expect(inCard(card, find.byType(PollDateTile)), findsOneWidget);
    expect(inCard(card, find.text('DEC')), findsOneWidget);
    expect(inCard(card, find.text(strings.eventCardPollDay)), findsOneWidget);
    expect(
      inCard(card, find.text('Picking a day · 3 to choose from')),
      findsOneWidget,
    );
    final vote = tester.widget<AppChip>(inCard(card, find.byType(AppChip)));
    expect(vote.label, strings.eventCardPollVote);
    expect(vote.tone, AppChipTone.needsYou);
    expect(vote.compact, isTrue);
    // Under This week, with Friendsgiving, today's.
    expect(onEvents('THIS WEEK'), findsOneWidget);
    expect(
      tester.getTopLeft(onEvents('THIS WEEK')).dy,
      lessThan(tester.getTopLeft(card).dy),
    );
  });

  testWidgets('the poll is never Up next: the soonest event with a day keeps '
      'the coral tile', (tester) async {
    final world = EventsWorld.of(jordan, [sam, jordan, alex, riley]);
    world.add('Holiday party', central(december(12), 20));
    addGameNight(world);
    await world.openEvents(tester);

    final party = tester.widget<EventCard>(cardOf('Holiday party'));
    expect(party.upNext, isTrue);
    expect(tester.widget<EventCard>(pollCard('Game night')).upNext, isFalse);
  });

  testWidgets('the tile is sunny-tint with its month in sunny-ink', (
    tester,
  ) async {
    final world = EventsWorld.of(jordan, [sam, jordan]);
    addGameNight(world);
    await world.openEvents(tester);

    final tile = inCard(pollCard('Game night'), find.byType(PollDateTile));
    final ground = tester.widget<DecoratedBox>(
      find.descendant(of: tile, matching: find.byType(DecoratedBox)).first,
    );
    final colors = tester.element(tile).colors;
    expect((ground.decoration as BoxDecoration).color, colors.sunnyTint);
    expect(
      tester
          .widget<Text>(find.descendant(of: tile, matching: find.text('DEC')))
          .style!
          .color,
      colors.sunnyInk,
    );
  });

  testWidgets('once you have voted on a day, Vote leaves the card', (
    tester,
  ) async {
    final world = EventsWorld.of(jordan, [sam, jordan, alex]);
    final id = addGameNight(world);
    await world.openEvents(tester);
    expect(
      inCard(pollCard('Game night'), find.text(strings.eventCardPollVote)),
      findsOneWidget,
    );

    final day = world.events.optionsOf(id).first.id;
    world.events.putVote(id, day, jordan.id, available: false);
    await pullDown(tester);
    expect(inCard(pollCard('Game night'), find.byType(AppChip)), findsNothing);
    expect(
      inCard(
        pollCard('Game night'),
        find.text('Picking a day · 3 to choose from'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the host, Can on every day, has no Vote', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan]);
    addGameNight(world);
    await world.openEvents(tester);
    expect(inCard(pollCard('Game night'), find.byType(AppChip)), findsNothing);
  });

  testWidgets('a day-only poll reads the same month on a phone in another '
      'zone, and a timed one its first day\'s month on this phone', (
    tester,
  ) async {
    final world = EventsWorld.of(jordan, [sam, jordan]);
    // 7 PM Central on Nov 30 is Dec 1 in Tokyo.
    addGameNight(world, days: [const CalendarDay(2026, 11, 30), december(2)]);
    await world.openEvents(
      tester,
      zone: const FakeTimeZone(Duration(hours: 9)),
    );
    expect(inCard(pollCard('Game night'), find.text('DEC')), findsOneWidget);
    expect(
      inCard(
        pollCard('Game night'),
        find.text('Picking a day · 2 to choose from'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the card opens the poll\'s event page, as any card does '
      '(Motion 14)', (tester) async {
    final world = EventsWorld.of(jordan, [sam, jordan]);
    final id = addGameNight(world);
    await world.openEvents(tester);
    final opener = tester.widget<EventCardOpener>(
      find.ancestor(
        of: pollCard('Game night'),
        matching: find.byType(EventCardOpener),
      ),
    );
    expect(opener.eventId, id);
    expect(opener.tabRoot, AppRoutes.events);
  });

  for (final reduceMotion in [false, true]) {
    testWidgets('after the pick, the next load crossfades the card: the ? '
        'tile takes the date and Vote gives way to the answer'
        '${reduceMotion ? ', the same with Reduce Motion on' : ''}', (
      tester,
    ) async {
      if (reduceMotion) {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
      }
      final world = EventsWorld.of(jordan, [sam, jordan, alex]);
      // Today, Saturday, the last day of this week: the card stays under
      // This week, in the same place, once picked.
      final id = addGameNight(world, days: [saturday, december(5)]);
      final today = world.events.optionsOf(id).first.id;
      world.events.putVote(id, today, jordan.id, available: true);
      await world.openEvents(tester);
      expect(onTab(find.byType(PollCardBody)), findsOneWidget);

      world.events.putPick(id, today);
      // The next load: the app back at the front, a pull down or midnight.
      ProviderScope.containerOf(
        tester.element(find.byType(EventsScreen)),
      ).invalidate(upcomingEventsProvider(world.groupId));
      // Partway: both faces, the poll's fading out.
      for (
        var i = 0;
        i < 100 && onTab(find.byType(EventCardBody)).evaluate().isEmpty;
        i++
      ) {
        await tester.pump();
      }
      expect(onTab(find.byType(EventCardBody)), findsOneWidget);
      expect(onTab(find.byType(PollCardBody)), findsOneWidget);
      await tester.pump(AppDurations.durationFast ~/ 2);
      final fades = tester
          .widgetList<FadeTransition>(
            find.ancestor(
              of: onTab(find.byType(PollCardBody)),
              matching: find.byType(FadeTransition),
            ),
          )
          .map((fade) => fade.opacity.value);
      expect(fades.any((o) => o > 0 && o < 1), isTrue);
      // Nothing moves or scales in a crossfade.
      expect(
        find.ancestor(
          of: onTab(find.byType(EventCardBody)),
          matching: find.byType(ScaleTransition),
        ),
        findsNothing,
      );

      await tester.pumpAndSettle();
      expect(onTab(find.byType(PollCardBody)), findsNothing);
      final card = cardOf('Game night');
      expect(inCard(card, find.text(strings.eventChipGoing)), findsOneWidget);
      expect(inCard(card, find.text(strings.eventCardPollVote)), findsNothing);
      expect(inCard(card, find.text('28')), findsOneWidget);
    });
  }
}
