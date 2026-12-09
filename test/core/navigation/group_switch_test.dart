// Switching groups (Sprint 16): every tab shows its root for the new group
// and nothing of the old group stays on any tab's stack; a push about
// another of the person's groups selects it first, then opens what it is
// about.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ModalRoute;
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/app_shell.dart';
import 'package:rounds/core/navigation/app_tabs.dart';
import 'package:rounds/core/navigation/group_landing.dart';
import 'package:rounds/core/navigation/group_switch_motion.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_last_group_store.dart';
import '../../support/fake_pushes.dart';
import '../../support/router_path.dart';

final sam = testPeople[0];
final jordan = testPeople[1];

/// Sam in two groups, The Usuals selected, each with an event.
class TwoGroups {
  TwoGroups() {
    crew = FakeCrewRepository(caller: () => auth.current?.id);
    usuals = crew.addGroup(name: 'The Usuals', members: [sam.id, jordan.id]);
    climbers = crew.addGroup(name: 'Climbers', members: [jordan.id, sam.id]);
    events = FakeEventsRepository.forCrew(crew, caller: () => auth.current?.id);
    dinner = _event(usuals, 'Friendsgiving');
    crag = _event(climbers, 'Crag day');
  }

  final auth = FakeAuth.signedInAs(sam);
  final lastGroup = FakeLastGroupStore();
  late final FakeCrewRepository crew;
  late final FakeEventsRepository events;
  late final String usuals;
  late final String climbers;
  late final String dinner;
  late final String crag;

  String _event(String groupId, String title) => events.addEvent(
    groupId: groupId,
    creatorId: jordan.id,
    title: title,
    start: StartsAt(testToday.add(const Duration(days: 3))),
  );

  Future<void> pump(WidgetTester tester, {FakePushMessages? pushes}) => pumpApp(
    tester,
    auth: auth,
    crew: crew,
    events: events,
    lastGroup: lastGroup,
    pushMessages: pushes,
  );
}

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(AppShell)));

GoRouter routerOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(AppShell)));

/// Switches to the tab at [index] as the tab bar does for another tab.
Future<void> openTab(WidgetTester tester, int index) async {
  tester
      .widget<StatefulNavigationShell>(find.byType(StatefulNavigationShell))
      .goBranch(index);
  await tester.pumpAndSettle();
}

int tabOf(String path) => appTabs.indexWhere((tab) => tab.path == path);

void main() {
  testWidgets('switching groups sends every tab back to its root, with '
      'nothing of the old group on any stack', (tester) async {
    final world = TwoGroups();
    await world.pump(tester);
    final container = containerOf(tester);
    expect(container.read(currentGroupIdProvider), world.usuals);

    // A page deep in Home, and another in Crew, for The Usuals.
    routerOf(tester).go(AppRoutes.eventOn(AppRoutes.home, world.dinner));
    await tester.pumpAndSettle();
    expect(find.byType(EventScreen), findsOneWidget);
    routerOf(tester).go(AppRoutes.crewManage);
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.crewManage);

    selectGroup(container.read, world.climbers);
    await tester.pumpAndSettle();

    expect(container.read(currentGroupIdProvider), world.climbers);
    expect(routerPath(tester), AppRoutes.crew);
    await openTab(tester, tabOf(AppRoutes.home));
    expect(routerPath(tester), AppRoutes.home);
    expect(find.byType(EventScreen), findsNothing);
    await openTab(tester, tabOf(AppRoutes.crew));
    expect(routerPath(tester), AppRoutes.crew);
    await tester.pump();
    expect(world.lastGroup.groups[sam.id], world.climbers);
  });

  testWidgets('every switch, not only the selector, plays the arrival '
      '(Motion 18)', (tester) async {
    final world = TwoGroups();
    await world.pump(tester);
    final container = containerOf(tester);
    final motion = container.read(groupSwitchMotionProvider);

    selectGroup(container.read, world.climbers);
    expect(motion.from, world.usuals);
    await tester.pumpAndSettle();
    // Home took its rise as it came back for The Climbers.
    expect(motion.takeHomeRise(), isFalse);
  });

  testWidgets('a switch that lands on a page shows the tab first, then '
      'slides the page in', (tester) async {
    final world = TwoGroups();
    await world.pump(tester);
    final container = containerOf(tester);
    final landing = AppRoutes.eventOn(AppRoutes.home, world.crag);

    selectGroup(container.read, world.climbers, landOn: landing);
    final paths = <String>[];
    double? firstShown;
    for (var frame = 0; frame < 10 && firstShown == null; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      paths.add(routerPath(tester));
      final page = find.byType(EventScreen);
      if (page.evaluate().isNotEmpty) {
        firstShown = ModalRoute.of(tester.element(page))!.animation!.value;
      }
    }
    // The tab's root came first, for the new group…
    expect(paths, contains(AppRoutes.home));
    expect(paths.indexOf(AppRoutes.home), lessThan(paths.indexOf(landing)));
    // …then the page arrived on its own transition, not already in place.
    expect(firstShown, isNotNull);
    expect(firstShown, lessThan(1));

    await tester.pumpAndSettle();
    expect(find.byType(EventScreen), findsOneWidget);
  });

  testWidgets('selecting the group already selected changes nothing', (
    tester,
  ) async {
    final world = TwoGroups();
    await world.pump(tester);
    routerOf(tester).go(AppRoutes.eventOn(AppRoutes.home, world.dinner));
    await tester.pumpAndSettle();

    expect(selectGroup(containerOf(tester).read, world.usuals), isFalse);
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.eventOn(AppRoutes.home, world.dinner));
  });

  testWidgets('a push about another of their groups selects it, then opens '
      'what it is about', (tester) async {
    final world = TwoGroups();
    final pushes = FakePushMessages();
    await world.pump(tester, pushes: pushes);
    routerOf(tester).go(AppRoutes.eventOn(AppRoutes.home, world.dinner));
    await tester.pumpAndSettle();

    pushes.tap(
      PushTarget(
        kind: PushKind.reminder,
        eventId: world.crag,
        groupId: world.climbers,
      ),
    );
    await tester.pumpAndSettle();

    expect(containerOf(tester).read(currentGroupIdProvider), world.climbers);
    expect(routerPath(tester), AppRoutes.eventOn(AppRoutes.home, world.crag));
    expect(find.byType(EventScreen), findsOneWidget);
    // Home's stack has the push's event only, not The Usuals' one.
    routerOf(tester).pop();
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.home);
  });

  testWidgets('a push about a group that isn\'t theirs, or about the '
      'selected one, opens as before', (tester) async {
    final world = TwoGroups();
    final pushes = FakePushMessages();
    await world.pump(tester, pushes: pushes);

    pushes.tap(
      PushTarget(
        kind: PushKind.reminder,
        eventId: world.dinner,
        groupId: 'not-theirs',
      ),
    );
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(currentGroupIdProvider), world.usuals);
    expect(routerPath(tester), AppRoutes.eventOn(AppRoutes.home, world.dinner));

    pushes.tap(
      PushTarget(
        kind: PushKind.eventChanged,
        eventId: world.dinner,
        groupId: world.usuals,
      ),
    );
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(currentGroupIdProvider), world.usuals);
  });

  test('a push\'s data carries its group', () {
    final target = PushTarget.fromData({
      PushTarget.kindKey: 'reminder',
      PushTarget.eventIdKey: 'e1',
      PushTarget.groupIdKey: 'g2',
    });
    expect(target?.groupId, 'g2');
    final birthday = PushTarget.fromData({
      PushTarget.kindKey: 'birthday',
      PushTarget.groupIdKey: 'g2',
    });
    expect(birthday?.groupId, 'g2');
    final none = PushTarget.fromData({
      PushTarget.kindKey: 'reminder',
      PushTarget.eventIdKey: 'e1',
    });
    expect(none?.groupId, isNull);
  });
}
