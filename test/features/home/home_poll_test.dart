// A date poll on Home (Sprint 7, decision 2): never Up next, it leads
// Coming up with the Events tab's poll card, Vote until you have voted
// and no RSVP choices; with only polls ahead, Home shows them under
// Coming up rather than "No plans yet".
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_card_opener.dart';
import 'package:rounds/features/events/no_plans_state.dart';
import 'package:rounds/features/events/poll_card_body.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/coming_up_card.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/home/up_next_card.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import '../events/events_support.dart';
import 'home_support.dart';

String addGameNight(EventsWorld world) => world.events.addPoll(
  groupId: world.groupId,
  creatorId: sam.id,
  title: 'Game night',
  days: [december(4), december(5), december(11)],
  time: const ClockTime(19, 0),
  dayZone: FakeTimeZone.central,
);

/// [finder] on Home only.
Finder onHomeTab(Finder finder) =>
    find.descendant(of: find.byType(HomeScreen), matching: finder);

List<String> comingUpTitles(WidgetTester tester) => [
  for (final card in tester.widgetList<ComingUpCard>(
    onHomeTab(find.byType(ComingUpCard)),
  ))
    card.summary.event.title,
];

Finder comingUpCard(String title) => find.ancestor(
  of: onHomeTab(find.text(title)),
  matching: find.byType(ComingUpCard),
);

void main() {
  testWidgets('the poll leads Coming up, ahead of the events after Up next, '
      'and the soonest event with a day stays Up next', (tester) async {
    final world = EventsWorld.of(jordan, [sam, jordan, alex]);
    world
      ..add(
        'Friendsgiving',
        central(saturday, 17),
        answers: {jordan: RsvpResponse.going},
      )
      ..add('Pizza + Mario Kart', central(december(3), 19))
      ..add('Holiday party', central(december(12), 20));
    addGameNight(world);
    await world.pump(tester);

    expect(
      tester
          .widget<UpNextCard>(onHomeTab(find.byType(UpNextCard)))
          .summary
          .event
          .title,
      'Friendsgiving',
    );
    expect(comingUpTitles(tester), ['Game night', 'Pizza + Mario Kart']);
  });

  testWidgets('its card is the poll card: Vote, and no RSVP choices', (
    tester,
  ) async {
    final world = EventsWorld.of(jordan, [sam, jordan]);
    world.add('Friendsgiving', central(saturday, 17));
    addGameNight(world);
    await world.pump(tester);

    final card = comingUpCard('Game night');
    expect(
      find.descendant(of: card, matching: find.byType(PollCardBody)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.byType(AppChoice<RsvpResponse>)),
      findsNothing,
    );
    expect(
      find.descendant(of: card, matching: find.text(strings.eventCardPollVote)),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: card,
        matching: find.text('Picking a day · 3 to choose from'),
      ),
      findsOneWidget,
    );
    final opener = tester.widget<EventCardOpener>(
      find.ancestor(of: card, matching: find.byType(EventCardOpener)),
    );
    expect(opener.tabRoot, AppRoutes.home);
  });

  testWidgets('with only a poll ahead, Home shows it under Coming up, with '
      'no Up next and not "No plans yet"', (tester) async {
    final world = EventsWorld.of(jordan, [sam, jordan]);
    addGameNight(world);
    await world.pump(tester);

    expect(onHomeTab(find.byType(UpNextCard)), findsNothing);
    expect(onHomeTab(find.byType(NoPlansState)), findsNothing);
    expect(onHome(strings.homeComingUp), findsOneWidget);
    expect(comingUpTitles(tester), ['Game night']);
  });

  testWidgets('a voted poll keeps its place, without Vote', (tester) async {
    final world = EventsWorld.of(jordan, [sam, jordan]);
    final id = addGameNight(world);
    world.events.putVote(
      id,
      world.events.optionsOf(id).last.id,
      jordan.id,
      available: true,
    );
    await world.pump(tester);
    final card = comingUpCard('Game night');
    expect(
      find.descendant(of: card, matching: find.byType(AppChip)),
      findsNothing,
    );
  });
}
