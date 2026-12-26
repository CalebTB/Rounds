// A past event's page (MvpEventPast; Sprint 5): what the event page shows
// once the event's day is over: the Past chip, the day and place, the went
// stat with guests, Who came, no RSVP and no More, and Do it again, which
// opens Create event filled in but for the day and time (decision 11).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_page.dart';
import 'package:rounds/features/event/past_event_page.dart';
import 'package:rounds/features/event/who_came_card.dart';
import 'package:rounds/features/event_form/event_form.dart';
import 'package:rounds/features/event_form/new_event_screen.dart';
import 'package:rounds/features/events/event_copy.dart';
import 'package:rounds/features/events/event_repeat.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/app_harness.dart';
import '../../support/fake_id_maker.dart';
import '../../support/fake_time_zone.dart';
import '../../support/real_font.dart';
import '../../support/router_path.dart';
import '../event_form/event_form_support.dart' show FormWorld;
import 'event_test_kit.dart';

/// Bonfire night on Sat, Oct 17 at 7 PM in Central, at Sam's backyard.
StartsAt bonfireStart([int year = 2026]) =>
    StartsAt(zone.momentAt(CalendarDay(year, 10, 17), const ClockTime(19, 0)));

/// Bonfire night, over, Alex signed in: Alex, Sam, Jordan, Riley and
/// Casey went, Casey with 3 guests, so 8 went (MvpEventPast).
(EventWorld, String) bonfireWorld({int year = 2026}) {
  final world = EventWorld(alex);
  final id = world.friendsgiving(
    host: sam,
    title: 'Bonfire night',
    start: bonfireStart(year),
    placeName: 'Sam’s backyard',
    address: '9 Elm Road',
    note: 'Bring a blanket.',
  );
  world.answers(id, {
    sam: RsvpResponse.going,
    jordan: RsvpResponse.going,
    alex: RsvpResponse.going,
    riley: RsvpResponse.going,
    morgan: RsvpResponse.maybe,
  });
  world.events.putAnswer(id, casey.id, RsvpResponse.going, guests: 3);
  return (world, id);
}

void main() {
  setUpAll(loadRoboto);

  testWidgets('a past event shows the Past chip, its day and place, how many '
      'went with guests, and Who came, with no RSVP and no More', (
    tester,
  ) async {
    final (world, id) = bonfireWorld();
    await world.pump(tester);
    await openEvent(tester, id);

    expect(onEvent(find.byType(PastEventPage)), findsOneWidget);
    expect(onEvent(find.byType(EventPage)), findsNothing);
    expect(onEvent(find.text(strings.pastEventChip)), findsOneWidget);
    expect(onEvent(find.text('Bonfire night')), findsOneWidget);
    expect(onEvent(find.text('Sat, Oct 17 · Sam’s backyard')), findsOneWidget);
    // The chip is on the title's line, after it, in the middle of the
    // line, and the day and place are under both (Caleb, Dec 25, 2026).
    final chip = tester.getRect(
      onEvent(find.widgetWithText(AppChip, strings.pastEventChip)),
    );
    final title = tester.getRect(onEvent(find.text('Bonfire night')));
    expect(chip.left, closeTo(title.right + AppSpacing.space3, 0.5));
    expect(chip.center.dy, closeTo(title.center.dy, 0.5));
    expect(
      tester.getRect(onEvent(find.text('Sat, Oct 17 · Sam’s backyard'))).top,
      greaterThanOrEqualTo(title.bottom),
    );
    // Five members and Casey's three guests.
    expect(onEvent(find.text('8')), findsOneWidget);
    expect(onEvent(find.text(strings.pastEventWent)), findsOneWidget);

    final card = onEvent(find.byType(WhoCameCard));
    expect(
      find.descendant(of: card, matching: find.text(strings.pastEventWhoCame)),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: card,
        matching: find.text('You, Sam, Jordan, Riley and 4 more'),
      ),
      findsOneWidget,
    );
    final faces = tester.widget<AppAvatarStack>(
      find.descendant(of: card, matching: find.byType(AppAvatarStack)),
    );
    expect(faces.people.map((p) => p.name), [
      'Alex',
      'Sam',
      'Jordan',
      'Riley',
      'Casey',
    ]);
    expect(faces.faceless, 3);
    expect(faces.semanticLabel, strings.eventsPastWent(8));

    expect(onEvent(find.byType(AppChoice<RsvpResponse>)), findsNothing);
    expect(moreButton, findsNothing);
    expect(onEvent(find.text(strings.eventWhosComing)), findsNothing);
    // Money comes later. The chat was cleared on Oct 24, 7 days after the
    // event (Sprint 9).
    expect(onEvent(find.textContaining('spent')), findsNothing);
    expect(
      onEvent(
        find.text(strings.pastEventChatCleared(DateTime.utc(2026, 10, 24), 7)),
      ),
      findsOneWidget,
    );
    // The tab bar stays.
    expect(find.byType(AppTabBar), findsOneWidget);
  });

  testWidgets('when everyone who went is named, the rest are called guests, '
      'never "more"', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(
      host: sam,
      title: 'Bonfire night',
      start: bonfireStart(),
      placeName: 'Sam’s backyard',
    );
    world.answers(id, {sam: RsvpResponse.going, alex: RsvpResponse.going});
    world.events.putAnswer(id, jordan.id, RsvpResponse.going, guests: 1);
    await world.pump(tester);
    await openEvent(tester, id);

    final card = onEvent(find.byType(WhoCameCard));
    expect(
      find.descendant(
        of: card,
        matching: find.text('You, Sam, Jordan and 1 guest'),
      ),
      findsOneWidget,
    );
    expect(strings.pastEventCameOneGuests('You', 2), 'You and 2 guests');
    expect(
      strings.pastEventCameFourGuests('You', 'Sam', 'Jordan', 'Riley', 3),
      'You, Sam, Jordan, Riley and 3 guests',
    );
  });

  testWidgets('the same event earlier today is still the event page: past '
      'only once its day is over (decision 8)', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(
      start: StartsAt(
        zone.momentAt(const CalendarDay(2026, 11, 28), const ClockTime(9, 0)),
      ),
    );
    await world.pump(tester);
    await openEvent(tester, id);
    expect(onEvent(find.byType(EventPage)), findsOneWidget);
    expect(onEvent(find.byType(PastEventPage)), findsNothing);
  });

  testWidgets('a day in an earlier year carries its year', (tester) async {
    final (world, id) = bonfireWorld(year: 2025);
    await world.pump(tester);
    await openEvent(tester, id);
    expect(
      onEvent(find.text('Fri, Oct 17, 2025 · Sam’s backyard')),
      findsOneWidget,
    );
  });

  testWidgets('nobody went: Who came says so, with no faces', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(start: bonfireStart());
    await world.pump(tester);
    await openEvent(tester, id);
    expect(onEvent(find.text(strings.pastEventNobodyCame)), findsOneWidget);
    expect(onEvent(find.byType(AppAvatarStack)), findsNothing);
    expect(onEvent(find.text('0')), findsOneWidget);
  });

  testWidgets('Do it again opens Create event filled in from the old event, '
      'with no day or time (decision 11)', (tester) async {
    final (world, id) = bonfireWorld();
    await world.pump(tester);
    await openEvent(tester, id);
    await tester.ensureVisible(onEvent(find.text(strings.pastEventDoItAgain)));
    await tester.tap(onEvent(find.text(strings.pastEventDoItAgain)));
    await tester.pumpAndSettle();

    expect(routerPath(tester), contains('/new-event'));
    final screen = tester.widget<NewEventScreen>(find.byType(NewEventScreen));
    expect(
      screen.copyOf,
      const EventCopy(
        title: 'Bonfire night',
        placeName: 'Sam’s backyard',
        address: '9 Elm Road',
        note: 'Bring a blanket.',
      ),
    );
    expect(find.text('Bonfire night'), findsOneWidget);
    expect(find.text('Bring a blanket.'), findsOneWidget);
    // Nothing changed yet: Cancel closes without asking.
    await tester.tap(find.text(strings.topBarCancel));
    await tester.pumpAndSettle();
    expect(find.byType(NewEventScreen), findsNothing);
  });

  test('a form opened with a copy has its words, no day, no time, Repeats '
      'Never and Secret Santa off, and asks before closing only once '
      'something changes', () {
    final world = FormWorld();
    final form = EventForm(
      target: NewEventIn(world.groupId),
      events: world.events,
      zone: () => FakeTimeZone.central,
      zoneName: () async => 'America/Chicago',
      ids: FakeIdMaker(['picked-id']),
      copyOf: const EventCopy(
        title: 'Bonfire night',
        placeName: 'Sam’s backyard',
        address: '9 Elm Road',
        note: 'Bring a blanket.',
      ),
    );
    addTearDown(form.dispose);
    expect(
      (form.title.text, form.placeName.text, form.address.text, form.note.text),
      ('Bonfire night', 'Sam’s backyard', '9 Elm Road', 'Bring a blanket.'),
    );
    expect(
      (form.day, form.time, form.repeat, form.secretSanta),
      (null, null, null, false),
    );
    expect(form.isNew, isTrue);
    expect(form.complete, isFalse);
    expect(form.hasEdits, isFalse);

    form.pickDay(const CalendarDay(2026, 12, 12));
    expect(form.hasEdits, isTrue);
    expect(form.complete, isTrue);
    expect(form.draft?.title, 'Bonfire night');
  });

  test('the copy leaves out the repeat and Secret Santa', () {
    final world = EventWorld(alex);
    final id = world.events.addEvent(
      groupId: world.groupId,
      creatorId: sam.id,
      title: 'Game night',
      start: bonfireStart(),
      secretSanta: true,
      repeat: EventRepeat.weekly,
    );
    final copy = EventCopy.of(world.events.eventWith(id)!);
    expect(copy, const EventCopy(title: 'Game night'));
  });
}
