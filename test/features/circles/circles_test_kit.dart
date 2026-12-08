import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_circles_repository.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_events_repository.dart';

final sam = testPeople[0];
final jordan = testPeople[1];

/// "The Usuals", all seven test people, with three circles:
///
/// - Climbers, started by Sam, with Jordan and [testPeople] 2 and 3;
/// - Book club, started by Jordan, with Sam and [testPeople] 4;
/// - Quiet ones, started by [testPeople] 5 with 6, which Sam isn't in.
///
/// Climbers has one event coming up, Bouldering; the whole group has
/// Trivia night.
class CircleWorld {
  CircleWorld({TestPerson? as}) {
    auth = FakeAuth.signedInAs(as ?? sam);
    crew = FakeCrewRepository(caller: () => auth.current?.id);
    groupId = crew.addGroup(
      name: 'The Usuals',
      members: [for (final person in testPeople) person.id],
    );
    circles = FakeCirclesRepository(caller: () => auth.current?.id);
    events = FakeEventsRepository.forCrew(
      crew,
      caller: () => auth.current?.id,
      clock: FakeClock(testToday),
    );
    climbers = circles.addCircle(
      groupId: groupId,
      name: 'Climbers',
      creatorId: sam.id,
      memberIds: [jordan.id, testPeople[2].id, testPeople[3].id],
    );
    bookClub = circles.addCircle(
      groupId: groupId,
      name: 'Book club',
      creatorId: jordan.id,
      memberIds: [sam.id, testPeople[4].id],
    );
    circles.addCircle(
      groupId: groupId,
      name: 'Quiet ones',
      creatorId: testPeople[5].id,
      memberIds: [testPeople[6].id],
    );
    events.addEvent(
      groupId: groupId,
      creatorId: sam.id,
      title: 'Bouldering',
      start: StartsAt(testToday.add(const Duration(days: 7))),
      circleId: climbers,
    );
    events.addEvent(
      groupId: groupId,
      creatorId: jordan.id,
      title: 'Trivia night',
      start: StartsAt(testToday.add(const Duration(days: 3))),
    );
  }

  late final FakeAuth auth;
  late final FakeCrewRepository crew;
  late final FakeCirclesRepository circles;
  late final FakeEventsRepository events;
  late final String groupId;
  late final String climbers;
  late final String bookClub;

  /// Pumps the app on this world, on [phone] at [textScale].
  Future<void> pump(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) => pumpApp(
    tester,
    auth: auth,
    crew: crew,
    events: events,
    circles: circles,
    clock: FakeClock(testToday),
    phone: phone,
    textScale: textScale,
  );
}

/// Goes to [location] and lets it settle.
Future<void> goTo(WidgetTester tester, String location) async {
  GoRouter.of(tester.element(find.byType(AppTabBar))).go(location);
  await tester.pumpAndSettle();
}

/// Pushes [location] over where the app is, and lets it settle.
Future<void> pushTo(WidgetTester tester, String location) async {
  GoRouter.of(tester.element(find.byType(AppTabBar))).push(location);
  await tester.pumpAndSettle();
}
