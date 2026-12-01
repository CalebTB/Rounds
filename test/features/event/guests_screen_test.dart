// The guest list (MvpGuests), opened from Who's coming's See all: its
// parts in order, No reply yet, Going, Maybe, Can't go, each with its
// count; going with guests counts the guests ("Going with 2 guests counts
// as 3", Sprint 5); the host marked Host and you as You; "+1 guest" and
// "Invited N days ago"; no Nudge for a member (the host's is in
// guests_nudge_test.dart); the tab bar kept; its loading,
// couldn't load and not found states; and a cancelled event's list.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/guests_screen.dart';
import 'package:rounds/features/event/guests_skeleton.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/app_harness.dart';
import 'event_test_kit.dart';

/// [finder] on the guest list only.
Finder onGuests(Finder finder) =>
    find.descendant(of: find.byType(GuestsScreen), matching: finder);

/// Taps Who's coming's See all and lets the list settle.
Future<void> seeAll(WidgetTester tester) async {
  await tester.tap(onEvent(find.text(strings.eventSeeAll)));
  await tester.pumpAndSettle();
}

/// The parts' headings, top to bottom, as they read.
List<String> headings(WidgetTester tester) => [
  for (final group in tester.widgetList<AppListGroup>(
    onGuests(find.byType(AppListGroup)),
  ))
    group.label!.toUpperCase(),
];

/// The rows' names and lines, part by part.
List<List<(String, String?)>> rows(WidgetTester tester) => [
  for (final group in tester.widgetList<AppListGroup>(
    onGuests(find.byType(AppListGroup)),
  ))
    [
      for (final row in group.children.cast<AppListRow>())
        (row.title, row.subtitle),
    ],
];

/// Five days before noon on Nov 28 in Central.
final fiveDaysAgo = zone.momentAt(
  const CalendarDay(2026, 11, 23),
  const ClockTime(9, 0),
);

void main() {
  testWidgets('See all opens the list in the same tab, keeping the tab bar; '
      'back reads the event\'s title and goes back to it', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    await seeAll(tester);

    expect(find.byType(GuestsScreen).hitTestable(), findsOneWidget);
    expect(find.byType(AppTabBar), findsOneWidget);
    expect(
      find.descendant(
        of: onGuests(find.byType(TopBarBack)),
        matching: find.text('Friendsgiving'),
      ),
      findsOneWidget,
    );
    expect(onGuests(find.text(strings.guestsTitle)), findsOneWidget);

    await tester.tap(onGuests(find.byType(TopBarBack)));
    await tester.pumpAndSettle();
    expect(find.byType(GuestsScreen), findsNothing);
    expect(onEvent(find.text(strings.eventWhosComing)), findsOneWidget);
  });

  testWidgets('the parts come in order, No reply yet, Going, Maybe, Can\'t '
      'go, each with its count; Going counts the guests; the host leads, '
      'then you, then the rest in the order they answered', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(createdAt: fiveDaysAgo);
    // Riley answers first, then Jordan, the host; then the others.
    world.events
      ..putAnswer(id, riley.id, RsvpResponse.going, guests: 1)
      ..putAnswer(id, jordan.id, RsvpResponse.going)
      ..putAnswer(id, alex.id, RsvpResponse.going, guests: 2)
      ..putAnswer(id, sam.id, RsvpResponse.maybe)
      ..putAnswer(id, casey.id, RsvpResponse.no);
    await world.pump(tester);
    await openEvent(tester, id);
    // 3 people and 3 guests: 6 going.
    expect(counts(6, 1, 2), findsOneWidget);
    await seeAll(tester);

    expect(
      onGuests(find.text(strings.guestsCountsWithGuests(6, 3, 1, 2))),
      findsOneWidget,
    );
    expect(
      strings.guestsCountsWithGuests(8, 2, 1, 1),
      '8 going, 2 of them guests · 1 maybe · 1 no reply',
    );
    expect(headings(tester), [
      'NO REPLY YET · 2',
      'GOING · 6',
      'MAYBE · 1',
      'CAN’T GO · 1',
    ]);
    expect(rows(tester), [
      [('Morgan', 'Invited 5 days ago'), ('Taylor', 'Invited 5 days ago')],
      [('Jordan', 'Host'), ('You', '+2 guests'), ('Riley', '+1 guest')],
      [('Sam', null)],
      [('Casey', null)],
    ]);
    // Alex is a member: no Nudge, which only the host sees, and nothing
    // on the list is tapped.
    expect(onGuests(find.text('Nudge')), findsNothing);
    expect(onGuests(find.byType(AppButton)), findsNothing);
  });

  testWidgets('a part with nobody in it is left out; with no guests the '
      'counts read as Who\'s coming\'s', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    world.answers(id, {jordan: RsvpResponse.going});
    await world.pump(tester);
    await openEvent(tester, id);
    await seeAll(tester);
    expect(headings(tester), ['NO REPLY YET · 6', 'GOING · 1']);
    expect(onGuests(find.text(strings.eventCounts(1, 0, 6))), findsOneWidget);
  });

  testWidgets('"Invited" counts from when the event was made, or from when '
      'they joined if that was later', (tester) async {
    // Made before anyone joined (they joined on Nov 1): from the join.
    final world = EventWorld(alex, members: [jordan, alex]);
    final id = world.friendsgiving(createdAt: DateTime.utc(2026, 10, 20));
    await world.pump(tester);
    await openEvent(tester, id);
    await seeAll(tester);
    expect(rows(tester).first, [
      ('Jordan', strings.guestsLineTwo('Host', 'Invited 27 days ago')),
      ('You', 'Invited 27 days ago'),
    ]);
  });

  testWidgets('"Invited today" and "Invited yesterday"', (tester) async {
    expect(strings.guestsInvited(0), 'Invited today');
    expect(strings.guestsInvited(1), 'Invited yesterday');
    expect(strings.guestsInvited(5), 'Invited 5 days ago');
  });

  testWidgets('your own answer still saving shows on the list', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    world.events.answerHold = Completer();
    await answer(tester, strings.eventRsvpMaybe);
    await seeAll(tester);
    expect(headings(tester), ['NO REPLY YET · 6', 'MAYBE · 1']);
    world.events.answerHold!.complete();
    await tester.pumpAndSettle();
    expect(headings(tester), ['NO REPLY YET · 6', 'MAYBE · 1']);
  });

  group('states', () {
    testWidgets('opened on its own, it shows the skeleton while the event '
        'loads', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      final hold = world.events.eventHold = Completer();
      await world.pump(tester);
      openGuestsOn(tester, id);
      await tester.pump();
      // The skeleton waits out its quiet start before it shows.
      await tester.pump(LoadingTiming.quietFor);
      await tester.pump(AppDurations.durationBase);
      expect(onGuests(find.byType(GuestsSkeleton)), findsOneWidget);
      expect(onGuests(find.text(strings.guestsTitle)), findsNothing);
      hold.complete();
      await tester.pumpAndSettle();
      expect(onGuests(find.byType(GuestsSkeleton)), findsNothing);
      expect(onGuests(find.text(strings.guestsTitle)), findsOneWidget);
    });

    testWidgets('couldn\'t load says so with Try again, which loads it', (
      tester,
    ) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      world.events.eventError = const EventsFailure(EventsProblem.unreachable);
      await world.pump(tester);
      openGuestsOn(tester, id);
      await tester.pumpAndSettle();
      expect(onGuests(find.text(strings.eventLoadFailedTitle)), findsOneWidget);

      world.events.eventError = null;
      await tester.tap(
        onGuests(
          find.widgetWithText(AppButton, strings.errorStateTryAgain),
        ).first,
      );
      await tester.pumpAndSettle();
      expect(onGuests(find.text(strings.guestsTitle)), findsOneWidget);
    });

    testWidgets('an event that isn\'t there says so and offers the way '
        'back', (tester) async {
      final world = EventWorld(alex);
      await world.pump(tester);
      openGuestsOn(tester, 'no-such-event');
      await tester.pumpAndSettle();
      expect(onGuests(find.text(strings.eventNotFoundTitle)), findsOneWidget);
    });
  });

  testWidgets('a cancelled event\'s list reads "Who was coming", the same '
      'parts, and no "Invited"', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(createdAt: fiveDaysAgo, cancelled: true);
    world.answers(id, {jordan: RsvpResponse.going});
    await world.pump(tester);
    await openEvent(tester, id);
    expect(onEvent(find.text(strings.eventWhoWasComing)), findsOneWidget);
    await seeAll(tester);
    expect(onGuests(find.text(strings.eventWhoWasComing)), findsOneWidget);
    expect(onGuests(find.text(strings.guestsTitle)), findsNothing);
    expect(headings(tester), ['NO REPLY YET · 6', 'GOING · 1']);
    expect(onGuests(find.textContaining('Invited')), findsNothing);
  });
}
