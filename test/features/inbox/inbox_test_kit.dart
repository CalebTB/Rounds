import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_messages.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/inbox/bell_button.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_inbox_repository.dart';
import '../../support/fake_money_repository.dart';
import '../../support/fake_online_status.dart';
import '../../support/fake_time_zone.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final riley = testPeople[3];

/// The phone's zone for these tests: Central.
const zone = FakeTimeZone.central;

/// 5 PM on Sat, Nov 28 in Central: the test's "now".
final fivePmInCentral = zone.momentAt(
  const CalendarDay(2026, 11, 28),
  const ClockTime(17, 0),
);

/// The Holiday party's start: Sat, Dec 12 at 8 PM in Central.
final holidayParty = StartsAt(
  zone.momentAt(const CalendarDay(2026, 12, 12), const ClockTime(20, 0)),
);

/// The phone's push service, with pushes the test sends in.
class FakePushes implements PushMessages {
  final _arrivals = StreamController<PushArrival>.broadcast();

  /// A push arrives while the app is open, for the bell list's row
  /// [notificationId].
  void arrive(PushTarget target, {required String notificationId}) =>
      _arrivals.add(
        PushArrival(
          target: target,
          notificationId: notificationId,
          title: 'Rounds',
        ),
      );

  @override
  PushPlatform get platform => PushPlatform.ios;

  @override
  Future<String?> token() async => null;

  @override
  Stream<String> get tokenChanges => const Stream.empty();

  @override
  Future<PushTarget?> openedApp() async => null;

  @override
  Stream<PushTarget> get taps => const Stream.empty();

  @override
  Stream<PushArrival> get arrivals => _arrivals.stream;
}

var _rows = 0;

/// A row of the list: Marcus's, here Jordan's, invite to the Holiday party
/// unless told otherwise, written [ago] before 5 PM.
InboxItem inboxRow({
  PushKind kind = PushKind.eventNew,
  String? id,
  String eventId = 'holiday-party',
  TestPerson? actor,
  bool noActor = false,
  String title = 'Holiday party',
  EventStart? start,
  Duration ago = const Duration(hours: 2),
  Set<InboxChange> changed = const {},
  ReminderLead? lead,
  String? groupId,
  String? groupName,
}) {
  final who = noActor ? null : (actor ?? jordan);
  return InboxItem(
    id: id ?? 'row-${++_rows}',
    kind: kind,
    eventId: eventId,
    actorId: who?.id,
    actorName: who?.firstName,
    title: title,
    start: start ?? holidayParty,
    timeZone: 'America/Chicago',
    changed: changed,
    lead: lead,
    groupId: groupId,
    groupName: groupName,
    createdAt: fivePmInCentral.subtract(ago),
  );
}

/// Alex's phone in Central at 5 PM, in a group of all seven test people,
/// with the bell's list in [inbox] and pushes from [pushes].
class InboxWorld {
  InboxWorld({TestPerson? me, List<InboxItem> items = const []})
    : auth = FakeAuth.signedInAs(me ?? alex),
      clock = FakeClock(fivePmInCentral) {
    crew = FakeCrewRepository(caller: () => auth.current?.id, clock: clock);
    groupId = crew.addGroup(
      name: 'The Usuals',
      members: [for (final person in testPeople) person.id],
    );
    events = FakeEventsRepository.forCrew(
      crew,
      caller: () => auth.current?.id,
      clock: clock,
      zone: zone,
    );
    inbox = FakeInboxRepository(items: items, clock: clock);
    money = FakeMoneyRepository(
      me: () => auth.current?.id,
      now: () => clock.now().toUtc(),
    );
  }

  final FakeAuth auth;
  final FakeClock clock;
  late final FakeCrewRepository crew;
  late final String groupId;
  late final FakeEventsRepository events;
  late final FakeInboxRepository inbox;

  /// Costs and shares (Sprint 10): what you still owe decides a Pay.
  late final FakeMoneyRepository money;

  /// The phone's connection: online unless a test says.
  final online = FakeOnlineStatus();
  final pushes = FakePushes();

  /// Pumps the app on [phone] at [textScale], the phone in [timeZone].
  Future<void> pump(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
    FakeTimeZone timeZone = zone,
    bool settle = true,
  }) => pumpApp(
    tester,
    auth: auth,
    crew: crew,
    events: events,
    inbox: inbox,
    money: money,
    online: online,
    pushMessages: pushes,
    clock: clock,
    timeZone: timeZone,
    phone: phone,
    textScale: textScale,
    settle: settle,
  );
}

/// The bell in Home's top bar.
Finder get bell => find.byType(BellButton);

/// The bell's icon button.
AppIconButton bellButton(WidgetTester tester) => tester.widget<AppIconButton>(
  find.descendant(of: bell, matching: find.byType(AppIconButton)),
);

/// [finder] on Notifications only, not on Home under it.
Finder onInbox(Finder finder) =>
    find.descendant(of: find.byType(InboxScreen), matching: finder);

/// Opens Notifications from its path in the Home tab, and lets it settle
/// unless [settle] is false.
Future<void> openInbox(WidgetTester tester, {bool settle = true}) async {
  GoRouter.of(
    tester.element(find.byType(AppTabBar)),
  ).go(AppRoutes.notifications);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}
