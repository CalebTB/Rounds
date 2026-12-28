import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/coming_faces.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/events/event_detail.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_calendar_adder.dart';
import '../../support/fake_chat_repository.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_event_photos.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/fake_limits_repository.dart';
import '../../support/fake_link_opener.dart';
import '../../support/fake_maps_opener.dart';
import '../../support/fake_money_repository.dart';
import '../../support/fake_nudge_repository.dart';
import '../../support/fake_santa_repository.dart';
import '../../support/fake_time_zone.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final riley = testPeople[3];
final casey = testPeople[4];
final morgan = testPeople[5];
final taylor = testPeople[6];

/// An events store that can hold the event's read, so a test can catch
/// the page loading, and can fail it as the repository does: with an
/// `EventsFailure`, or anything else.
class HeldEvents extends FakeEventsRepository {
  HeldEvents({required super.caller, required super.groupOf, super.clock});

  Completer<void>? eventHold;

  @override
  Future<EventDetail> event(String eventId) async {
    await eventHold?.future;
    return super.event(eventId);
  }
}

/// The phone's zone for the event page's tests: Central, with the clock
/// at noon there on Nov 28.
const zone = FakeTimeZone.central;

/// Noon on Nov 28 in Central.
final noonInCentral = zone.momentAt(
  const CalendarDay(2026, 11, 28),
  const ClockTime(12, 0),
);

/// A group in memory with [me] signed in: [members], all seven test people
/// unless given, in "The Usuals", the first its owner, and its events.
class EventWorld {
  EventWorld(TestPerson me, {List<TestPerson>? members})
    : auth = FakeAuth.signedInAs(me),
      clock = FakeClock(noonInCentral) {
    crew = FakeCrewRepository(caller: () => auth.current?.id, clock: clock);
    groupId = crew.addGroup(
      name: 'The Usuals',
      members: [for (final person in members ?? testPeople) person.id],
    );
    events = HeldEvents(
      caller: () => auth.current?.id,
      groupOf: crew.groupOf,
      clock: clock,
    );
  }

  final FakeAuth auth;
  final FakeClock clock;
  late final FakeCrewRepository crew;
  late final String groupId;
  late final HeldEvents events;

  /// The phone's maps apps: an iPhone with Apple Maps unless a test says.
  final maps = FakeMapsOpener();

  /// The phone's add-event screen.
  final calendar = FakeCalendarAdder();

  /// The host's nudges.
  final nudges = FakeNudgeRepository();

  /// `app_config`'s limits, chat's 7 days among them.
  final limits = FakeLimitsRepository();

  /// What the group has (limits-1): no Rounds+, unless a test says so.
  final groupLimits = FakeGroupLimitsRepository();

  /// The events' chats, read as the signed-in person (Sprint 9).
  late final chat = FakeChatRepository(
    caller: () => auth.current?.id,
    now: () => clock.now().toUtc(),
  );

  /// The group's costs, read as the signed-in person (Sprint 10).
  late final money = FakeMoneyRepository(
    me: () => auth.current?.id,
    now: () => clock.now().toUtc(),
  );

  /// Where pay links open (money-1's pay sheet).
  final links = FakeLinkOpener();

  /// The events' photos and the group's Rounds+ (photos-1). The group has
  /// never had it unless a test says so (`photos.passes`), so an event
  /// that isn't over looks as it did before photos; the tests of the two
  /// pages give it Rounds+.
  late final photos = FakeEventPhotos(
    passes: {groupId: const PhotosPass(PhotosPassState.never)},
  );

  /// Friendsgiving as MvpEvent has it: Jordan's, Sat, Nov 28 at 5 PM in
  /// Central, at Jordan's place, with the note.
  String friendsgiving({
    TestPerson? host,
    String title = 'Friendsgiving',
    EventStart? start,
    String? placeName = 'Jordan’s place',
    String? address = '214 Maple Street, Springfield',
    String? note = 'Doors at 5, food around 6.',
    DateTime? createdAt,
    bool cancelled = false,
    bool bringListOn = false,
    bool secretSanta = false,
    int? costPerHeadCents,
  }) => events.addEvent(
    groupId: groupId,
    creatorId: (host ?? jordan).id,
    title: title,
    start:
        start ??
        StartsAt(
          zone.momentAt(
            const CalendarDay(2026, 11, 28),
            const ClockTime(17, 0),
          ),
        ),
    placeName: placeName,
    address: address,
    note: note,
    createdAt: createdAt,
    cancelled: cancelled,
    bringListOn: bringListOn,
    secretSanta: secretSanta,
    costPerHeadCents: costPerHeadCents,
  );

  /// [people]'s answers, given on their own phones, in this order.
  void answers(String eventId, Map<TestPerson, RsvpResponse> people) {
    for (final entry in people.entries) {
      events.putAnswer(eventId, entry.key.id, entry.value);
    }
  }

  /// Pumps the app on [phone] at [textScale], the phone in [timeZone],
  /// Secret Santa reading [santa] when given.
  Future<void> pump(
    WidgetTester tester, {
    FakeSantaRepository? santa,
    Phone phone = everydayPhone,
    double textScale = 1,
    FakeTimeZone timeZone = zone,
  }) => pumpApp(
    tester,
    auth: auth,
    crew: crew,
    events: events,
    maps: maps,
    calendar: calendar,
    nudges: nudges,
    chat: chat,
    money: money,
    limits: limits,
    groupLimits: groupLimits,
    santa: santa,
    clock: clock,
    timeZone: timeZone,
    phone: phone,
    textScale: textScale,
    links: links,
    eventPhotos: photos,
  );
}

/// Opens the event page for [eventId] inside the tab at [tab], as a card
/// does, and lets it settle unless [settle] is false.
Future<void> openEvent(
  WidgetTester tester,
  String eventId, {
  String tab = AppRoutes.events,
  bool settle = true,
}) async {
  GoRouter.of(
    tester.element(find.byType(AppTabBar)),
  ).go(AppRoutes.eventOn(tab, eventId));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// Opens [eventId]'s guest list straight from its path, in Events.
void openGuestsOn(WidgetTester tester, String eventId) => GoRouter.of(
  tester.element(find.byType(AppTabBar)),
).go(AppRoutes.guestsOn(AppRoutes.events, eventId));

/// [finder] on the event page only, not on the tab under it.
Finder onEvent(Finder finder) =>
    find.descendant(of: find.byType(EventScreen), matching: finder);

/// The host's More button.
Finder get moreButton => onEvent(
  find.byWidgetPredicate(
    (widget) =>
        widget is AppIconButton &&
        widget.semanticLabel == strings.eventMoreOptions,
  ),
);

/// The RSVP choice on the page.
AppChoice<RsvpResponse> rsvp(WidgetTester tester) =>
    tester.widget<AppChoice<RsvpResponse>>(
      onEvent(find.byType(AppChoice<RsvpResponse>)),
    );

/// Taps the answer labelled [label] and lets it settle.
Future<void> answer(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: onEvent(find.byType(AppChoice<RsvpResponse>)),
      matching: find.text(label),
    ),
  );
  await tester.pumpAndSettle();
}

/// The counts line, as it reads now.
Finder counts(int going, int maybe, int noReply) =>
    onEvent(find.text(strings.eventCounts(going, maybe, noReply)));

/// The names on the faces under Who's coming, in the order they show.
List<String> faces(WidgetTester tester) => [
  for (final avatar in tester.widgetList<AppAvatar>(
    find.descendant(
      of: onEvent(find.byType(ComingFaces)),
      matching: find.byType(AppAvatar),
    ),
  ))
    avatar.name,
];

/// The "+N" circle's words, or null when there is none.
String? moreFaces(WidgetTester tester) {
  final more = find.descendant(
    of: onEvent(find.byType(ComingFaces)),
    matching: find.textContaining('+'),
  );
  if (more.evaluate().isEmpty) return null;
  return tester.widget<Text>(more).data;
}

/// Pulls the page down far enough to refresh.
Future<void> pullDown(WidgetTester tester) async {
  await tester.fling(
    onEvent(find.byType(Scrollable)).first,
    const Offset(0, 500),
    1000,
  );
  await tester.pump();
}

/// The button labelled [label] on the page. A button that can load lays
/// out both its faces, so its words are found twice: this is the one
/// button.
Finder pageButton(String label) =>
    onEvent(find.widgetWithText(AppButton, label)).first;
