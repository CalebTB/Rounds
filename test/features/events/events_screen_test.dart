// The Events tab (MvpEvents, MvpEventsEmpty): the upcoming events under
// This week and each month, each card's tile, details and chip, the empty
// state, the first load, the failed load and the pull down, on fake
// repositories through the real app.
import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_card.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/events/events_skeleton.dart';
import 'package:rounds/features/events/events_view.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import '../../support/real_font.dart';
import '../../support/router_path.dart';
import '../home/home_support.dart';
import 'events_support.dart';

/// The board's four events (MvpEvents), seen by Sam: Friendsgiving today,
/// then three in December, one waiting on him.
EventsWorld boardWorld() {
  final world = EventsWorld.of(sam, [sam, jordan, alex, riley]);
  world
    ..add(
      'Friendsgiving',
      central(saturday, 17),
      place: 'Jordan’s place',
      host: jordan,
      answers: {
        jordan: RsvpResponse.going,
        sam: RsvpResponse.going,
        alex: RsvpResponse.going,
        riley: RsvpResponse.maybe,
      },
    )
    ..add(
      'Pizza + Mario Kart',
      central(december(3), 19),
      place: 'Sam’s',
      answers: {sam: RsvpResponse.going, jordan: RsvpResponse.going},
    )
    ..add('Holiday party', central(december(12), 20), place: 'Marcus’s')
    ..add(
      'Secret Santa swap',
      central(december(19), 18),
      place: 'Priya’s',
      answers: {sam: RsvpResponse.maybe},
    );
  return world;
}

DateTile tileOf(WidgetTester tester, String title) => tester.widget<DateTile>(
  find.descendant(of: cardOf(title), matching: find.byType(DateTile)),
);

AppChip chipOf(WidgetTester tester, String title) => tester.widget<AppChip>(
  find.descendant(of: cardOf(title), matching: find.byType(AppChip)),
);

/// The words in [title]'s card's tile.
List<String> tileWords(WidgetTester tester, String title) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(
      of: find.descendant(of: cardOf(title), matching: find.byType(DateTile)),
      matching: find.byType(Text),
    ),
  ))
    text.data!,
];

/// The error state on the Events tab, not Home's behind it.
final errorOnEvents = find.descendant(
  of: find.byType(EventsScreen),
  matching: find.byType(ErrorState),
);

Future<void> pullDown(WidgetTester tester, Finder from) async {
  await tester.fling(from, const Offset(0, 500), 1000);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRoboto);

  testWidgets('the board: This week, then December, soonest first, each card '
      'with its tile, its details and your answer (MvpEvents)', (tester) async {
    final semantics = tester.ensureSemantics();
    await boardWorld().openEvents(tester);

    expect(topBarText(strings.tabEvents), findsOneWidget);
    expect(cardTitles(tester), [
      'Friendsgiving',
      'Pizza + Mario Kart',
      'Holiday party',
      'Secret Santa swap',
    ]);

    // The headings, in upper case, This week above its one event and
    // December above the rest.
    final thisWeek = tester.getRect(onEvents('THIS WEEK'));
    final decemberHeading = tester.getRect(onEvents('DECEMBER'));
    expect(
      thisWeek.bottom,
      lessThan(tester.getRect(cardOf('Friendsgiving')).top),
    );
    expect(
      tester.getRect(cardOf('Friendsgiving')).bottom,
      lessThan(decemberHeading.top),
    );
    expect(
      decemberHeading.bottom,
      lessThan(tester.getRect(cardOf('Pizza + Mario Kart')).top),
    );

    // The details: time · place · how many are going, on the phone's clock.
    expect(onEvents('5 PM · Jordan’s place · 3 going'), findsOneWidget);
    expect(onEvents('7 PM · Sam’s · 2 going'), findsOneWidget);
    expect(onEvents('8 PM · Marcus’s'), findsOneWidget);
    expect(onEvents('6 PM · Priya’s'), findsOneWidget);

    // The tiles: the weekday within seven days, the month after; coral
    // for the soonest only, coral-tint for the one waiting on Sam.
    expect(tileWords(tester, 'Friendsgiving'), ['SAT', '28']);
    expect(tileWords(tester, 'Pizza + Mario Kart'), ['THU', '3']);
    expect(tileWords(tester, 'Holiday party'), ['DEC', '12']);
    expect(tileOf(tester, 'Friendsgiving').state, DateTileState.upNext);
    expect(tileOf(tester, 'Pizza + Mario Kart').state, DateTileState.answered);
    expect(tileOf(tester, 'Holiday party').state, DateTileState.waitingOnYou);
    expect(tileOf(tester, 'Secret Santa swap').state, DateTileState.answered);
    final tiles = find.descendant(
      of: find.byType(EventsScreen),
      matching: find.byType(DateTile),
    );
    expect(
      tester
          .widgetList<DateTile>(tiles)
          .where((tile) => tile.state == DateTileState.upNext),
      hasLength(1),
    );
    for (final tile in tester.widgetList<DateTile>(tiles)) {
      expect(tile.size, DateTileSize.standard);
    }

    // The chips: compact, your answer, or Reply.
    for (final (title, label, tone) in [
      ('Friendsgiving', strings.eventChipGoing, AppChipTone.positive),
      ('Pizza + Mario Kart', strings.eventChipGoing, AppChipTone.positive),
      ('Holiday party', strings.eventChipReply, AppChipTone.needsYou),
      ('Secret Santa swap', strings.eventChipMaybe, AppChipTone.pending),
    ]) {
      final chip = chipOf(tester, title);
      expect((chip.label, chip.tone, chip.compact), (label, tone, true));
      // The Events tab's chips carry no check (MvpEvents), and aren't
      // tapped: the card opens the event.
      expect(chip.showCheck, isFalse);
      expect(chip.onTap, isNull);
    }

    // A card is heard as one button: the whole day, then its words.
    final heard = tester
        .getSemantics(cardOf('Friendsgiving'))
        .getSemanticsData();
    expect(
      heard.label,
      'Saturday, November 28\nFriendsgiving\n'
      '5 PM · Jordan’s place · 3 going\n${strings.eventChipGoing}',
    );
    expect(heard.flagsCollection.isButton, isTrue);
    semantics.dispose();
  });

  testWidgets('Can\'t go reads Can\'t go, on fill', (tester) async {
    final world = EventsWorld.of(
      sam,
      [sam, jordan],
    )..add('Trivia', central(december(8), 19), answers: {sam: RsvpResponse.no});
    await world.openEvents(tester);
    final chip = chipOf(tester, 'Trivia');
    expect(
      (chip.label, chip.tone),
      (strings.eventChipCantGo, AppChipTone.neutral),
    );
    // The soonest is coral whatever your answer.
    expect(tileOf(tester, 'Trivia').state, DateTileState.upNext);
  });

  testWidgets('on one day an all-day event comes before the timed ones, and '
      'has no time', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan])
      ..add('Brunch', central(december(5), 10))
      ..add('Cabin weekend', StartsOn(december(5)), place: 'The lake')
      ..add('Dinner', central(december(5), 19, 30));
    await world.openEvents(tester);

    expect(cardTitles(tester), ['Cabin weekend', 'Brunch', 'Dinner']);
    expect(onEvents('The lake'), findsOneWidget);
    expect(onEvents('10 AM'), findsOneWidget);
    expect(onEvents('7:30 PM'), findsOneWidget);
  });

  testWidgets('what is empty is left out: no place, no time, nobody going', (
    tester,
  ) async {
    final world = EventsWorld.of(sam, [sam, jordan])
      ..add('Game night', StartsOn(december(1)))
      ..add('Movie', central(december(2), 20));
    await world.openEvents(tester);

    final words = find.descendant(
      of: cardOf('Game night'),
      matching: find.byType(Text),
    );
    // The title, the chip and the tile's two lines: no details line.
    expect(
      [for (final t in tester.widgetList<Text>(words)) t.data],
      ['Game night', strings.eventChipReply, 'TUE', '1'],
    );
    expect(onEvents('8 PM'), findsOneWidget);
  });

  testWidgets('a friend who left isn\'t counted as going, as on the event '
      'page', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan]);
    final id = world.add(
      'Picnic',
      central(december(6), 12),
      answers: {jordan: RsvpResponse.going},
    );
    // Alex answered, then left: the crew no longer has him.
    world.events.putAnswer(id, alex.id, RsvpResponse.going);
    await world.openEvents(tester);
    expect(onEvents('12 PM · 1 going'), findsOneWidget);
  });

  testWidgets('a phone set to Eastern shows 9 PM for an event made at 8 PM '
      'Central (Done when)', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan])
      ..add('Swap', central(december(19), 20), place: 'Priya’s');
    await world.openEvents(tester, zone: FakeTimeZone.eastern);
    expect(onEvents('9 PM · Priya’s'), findsOneWidget);
    expect(onEvents('8 PM · Priya’s'), findsNothing);
  });

  testWidgets('its date tile follows the phone: 11:30 PM Saturday in Central '
      'is Sunday in Eastern, under November', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan])
      ..add('Late show', central(saturday, 23, 30));
    await world.openEvents(tester, zone: FakeTimeZone.eastern);
    expect(tileWords(tester, 'Late show'), ['SUN', '29']);
    expect(onEvents('THIS WEEK'), findsNothing);
    expect(onEvents('NOVEMBER'), findsOneWidget);
    expect(onEvents('12:30 AM'), findsOneWidget);
  });

  testWidgets('the first days of next week are under their month, their '
      'tiles still naming the weekday', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan])
      ..add('Sunday run', StartsOn(const CalendarDay(2026, 11, 29)))
      ..add('Next Saturday', StartsOn(december(5)))
      ..add('Sunday after', StartsOn(december(6)));
    await world.openEvents(tester);
    expect(onEvents('THIS WEEK'), findsNothing);
    expect(tileWords(tester, 'Sunday run'), ['SUN', '29']);
    // Seven days on is still a weekday; eight is the month.
    expect(tileWords(tester, 'Next Saturday'), ['SAT', '5']);
    expect(tileWords(tester, 'Sunday after'), ['DEC', '6']);
  });

  testWidgets('a month in a later year carries its year', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan])
      ..add('New year', StartsOn(const CalendarDay(2027, 1, 1)));
    await world.openEvents(tester);
    expect(onEvents('JANUARY 2027'), findsOneWidget);
  });

  testWidgets('past events don\'t show; with none upcoming the tab says No '
      'plans yet, naming the group (MvpEventsEmpty)', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan])
      ..add('Last week', StartsOn(const CalendarDay(2026, 11, 21)))
      ..add('Last night', central(const CalendarDay(2026, 11, 27), 20));
    await world.openEvents(tester);

    expect(find.byType(EventCard), findsNothing);
    expect(onEvents(strings.eventsEmptyTitle), findsOneWidget);
    expect(onEvents(strings.eventsEmptyMessage(usuals)), findsOneWidget);
    expect(
      strings.eventsEmptyMessage(usuals),
      'Start something and everyone in The Usuals gets the invite.',
    );
    final start = buttonOf(tester, strings.eventsStartEvent);
    expect(
      (start.icon, start.size, start.tone),
      (AppIcons.plus, AppButtonSize.medium, AppButtonTone.primary),
    );
  });

  testWidgets('Start an event opens Create event', (tester) async {
    await EventsWorld.of(sam, [sam]).openEvents(tester);
    await tester.tap(buttonNamed(strings.eventsStartEvent));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.newEvent);
  });

  testWidgets('the "+" opens the New event sheet, whose Set a date opens '
      'Create event (Sprint 7); it and your avatar are the top '
      'bar\'s two buttons, and the Upcoming | Past switch sits under the bar, '
      'on Upcoming (Sprint 5)', (tester) async {
    final semantics = tester.ensureSemantics();
    await boardWorld().openEvents(tester);
    final bar = find.descendant(
      of: find.byType(EventsScreen),
      matching: find.byType(AppTopBar),
    );
    final plus = find.descendant(of: bar, matching: find.byType(AppIconButton));
    expect(plus, findsOneWidget);
    expect(
      tester.widget<AppIconButton>(plus).semanticLabel,
      strings.eventsNewEvent,
    );
    expect(find.descendant(of: bar, matching: find.text('Past')), findsNothing);
    final views = find.byType(AppViewSwitch<EventsView>);
    expect(views, findsOneWidget);
    expect(
      tester.widget<AppViewSwitch<EventsView>>(views).picked,
      EventsView.upcoming,
    );
    expect(tester.getRect(views).top, greaterThan(tester.getRect(bar).bottom));

    await tester.tap(plus);
    await tester.pumpAndSettle();
    expect(find.text(strings.newEventSheetTitle), findsOneWidget);
    await tester.tap(find.text(strings.newEventSheetSetADate));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.newEvent);
    semantics.dispose();
  });

  testWidgets('first load: nothing for the quiet wait, then the skeleton, '
      'then the events', (tester) async {
    final semantics = tester.ensureSemantics();
    final world = boardWorld();
    world.events.hold = Completer<void>();
    await world.openEvents(tester, settle: false);

    final skeleton = find.byType(EventsSkeleton);
    expect(skeleton, findsOneWidget);
    final quiet = find.descendant(
      of: skeleton,
      matching: find.byType(Visibility),
    );
    expect(tester.widget<Visibility>(quiet.first).visible, isFalse);
    await tester.pump(LoadingTiming.quietFor);
    expect(tester.widget<Visibility>(quiet.first).visible, isTrue);
    expect(find.bySemanticsLabel(strings.eventsLoadingLabel), findsOneWidget);

    world.events.hold!.complete();
    await tester.pumpAndSettle();
    expect(skeleton, findsNothing);
    expect(cardTitles(tester), hasLength(4));
    semantics.dispose();
  });

  testWidgets('a failed first load shows the error state, and Try again '
      'loads the events', (tester) async {
    final world = boardWorld();
    world.events.upcomingError = const EventsFailure(EventsProblem.unreachable);
    await world.openEvents(tester);

    expect(errorOnEvents, findsOneWidget);
    expect(onEvents(strings.eventsLoadFailedTitle), findsOneWidget);
    expect(onEvents(strings.eventsLoadFailedMessage), findsOneWidget);
    expect(find.byType(EventCard), findsNothing);

    world.events.upcomingError = null;
    await tester.tap(onEvents(strings.errorStateTryAgain));
    await tester.pumpAndSettle();
    expect(errorOnEvents, findsNothing);
    expect(cardTitles(tester), hasLength(4));
  });

  testWidgets('on the error state a pull down tries again', (tester) async {
    final world = boardWorld();
    world.events.upcomingError = const EventsFailure(EventsProblem.unreachable);
    await world.openEvents(tester);
    world.events.upcomingError = null;
    await pullDown(tester, onEvents(strings.eventsLoadFailedTitle));
    expect(cardTitles(tester), hasLength(4));
  });

  testWidgets('every other test person sees an event after a pull down: one '
      'made on another phone shows in its place (Done when)', (tester) async {
    final world = EventsWorld.of(jordan, [sam, jordan, alex])
      ..add('Pizza + Mario Kart', central(december(3), 19));
    await world.openEvents(tester);
    expect(cardTitles(tester), ['Pizza + Mario Kart']);

    // Sam makes the swap on his phone.
    world.add('Secret Santa swap', central(december(1), 18), place: 'Priya’s');
    await pullDown(tester, cardOf('Pizza + Mario Kart'));

    expect(cardTitles(tester), ['Secret Santa swap', 'Pizza + Mario Kart']);
    expect(chipOf(tester, 'Secret Santa swap').label, strings.eventChipReply);
    expect(tileOf(tester, 'Secret Santa swap').state, DateTileState.upNext);
  });

  testWidgets('from No plans yet a pull down brings the first event in', (
    tester,
  ) async {
    final world = EventsWorld.of(jordan, [sam, jordan]);
    await world.openEvents(tester);
    expect(onEvents(strings.eventsEmptyTitle), findsOneWidget);

    world.add('Friendsgiving', central(saturday, 17));
    await pullDown(tester, onEvents(strings.eventsEmptyTitle));
    expect(cardTitles(tester), ['Friendsgiving']);
  });

  testWidgets('a failed pull down keeps the list and says so', (tester) async {
    final world = boardWorld();
    await world.openEvents(tester);

    world.events.upcomingError = const EventsFailure(EventsProblem.unreachable);
    await pullDown(tester, cardOf('Friendsgiving'));

    expect(errorOnEvents, findsNothing);
    expect(cardTitles(tester), hasLength(4));
    expect(find.text(strings.refreshFailed), findsOneWidget);
  });

  testWidgets('many events all show, in order, as the list scrolls', (
    tester,
  ) async {
    final world = EventsWorld.of(sam, [sam, jordan]);
    for (var day = 1; day <= 31; day++) {
      world.add('Event $day', central(december(day), 18));
    }
    await world.openEvents(tester);
    expect(cardTitles(tester), [for (var d = 1; d <= 31; d++) 'Event $d']);
    expect(cardOf('Event 31').hitTestable(), findsNothing, reason: 'below');
    await tester.ensureVisible(cardOf('Event 31'));
    await tester.pumpAndSettle();
    expect(cardOf('Event 31').hitTestable(), findsOneWidget);
    expect(
      onEvents('DECEMBER').hitTestable(),
      findsNothing,
      reason: 'scrolled past it',
    );
  });

  testWidgets('long titles and places keep to one line each and end in "…" '
      '(Card README)', (tester) async {
    const title = 'Saturday Morning Pancake Supper Club Annual Holiday Bash!!';
    const place = 'The big yellow house at the very end of Maple Street, Apt 2';
    final world = EventsWorld.of(sam, [sam, jordan])
      ..add(title, central(december(4), 18), place: place);
    await world.openEvents(tester);

    final words = tester.renderObjectList<RenderParagraph>(
      find.descendant(of: cardOf(title), matching: find.byType(RichText)),
    );
    final titleLine = words.firstWhere((p) => p.text.toPlainText() == title);
    final detailsLine = words.firstWhere(
      (p) => p.text.toPlainText().startsWith('6 PM'),
    );
    for (final line in [titleLine, detailsLine]) {
      expect(line.maxLines, 1);
      expect(line.overflow, TextOverflow.ellipsis);
      expect(line.didExceedMaxLines, isTrue);
    }
    // The chip keeps its word whole beside them.
    expect(chipOf(tester, title).label, strings.eventChipReply);
    expect(tester.getRect(cardOf(title)).width, lessThanOrEqualTo(390));
  });
}
