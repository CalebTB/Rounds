import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_shell.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/groups/group_summary.dart';
import 'package:rounds/features/groups/selector/group_selector_menu.dart';
import 'package:rounds/features/groups/selector/group_selector_pill.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_auth.dart';
import '../../../support/fake_crew_repository.dart';
import '../../../support/fake_events_repository.dart';
import '../../../support/fake_groups_repository.dart';
import '../../../support/fake_online_status.dart';
import '../../../support/fake_saved_groups_store.dart';

final sam = testPeople[0];
final jordan = testPeople[1];

/// Sam in The Usuals (selected, Friendsgiving next) and, with [three],
/// Climbers (Crag day next, one thing waiting on Sam) and Roommates
/// (nothing planned). With [count] 2 Sam has The Usuals and Climbers, with
/// 1 The Usuals alone (Climbers is Jordan's only).
class SelectorWorld {
  SelectorWorld({int count = 3, String usualsName = 'The Usuals'}) {
    crew = FakeCrewRepository(caller: () => auth.current?.id);
    usuals = crew.addGroup(name: usualsName, members: [sam.id, jordan.id]);
    climbers = crew.addGroup(
      name: 'Climbers',
      members: [jordan.id, if (count > 1) sam.id],
    );
    if (count > 2) {
      roommates = crew.addGroup(name: 'Roommates', members: [sam.id]);
    }
    events = FakeEventsRepository.forCrew(crew, caller: () => auth.current?.id);
    groups = FakeGroupsRepository(crew, caller: () => auth.current?.id);
    _event(usuals, 'Friendsgiving');
    _event(climbers, 'Crag day');
    groups.extras[usuals] = (row) => _next(row, 'Friendsgiving');
    groups.extras[climbers] = (row) => _next(row, 'Crag day', waiting: 1);
  }

  final auth = FakeAuth.signedInAs(sam);
  final online = FakeOnlineStatus();
  final savedGroups = FakeSavedGroupsStore();
  late final FakeCrewRepository crew;
  late final FakeEventsRepository events;
  late final FakeGroupsRepository groups;
  late final String usuals;
  late final String climbers;
  String? roommates;

  static final DateTime nextStart = testToday.add(const Duration(days: 3));

  void _event(String groupId, String title) => events.addEvent(
    groupId: groupId,
    creatorId: jordan.id,
    title: title,
    start: StartsAt(nextStart),
  );

  GroupSummary _next(GroupSummary row, String title, {int waiting = 0}) =>
      GroupSummary(
        groupId: row.groupId,
        name: row.name,
        role: row.role,
        muted: row.muted,
        joinedAt: row.joinedAt,
        memberCount: row.memberCount,
        ownerName: row.ownerName,
        waitingCount: waiting,
        nextEventId: 'next-${row.groupId}',
        nextEventTitle: title,
        nextEventStartsAt: nextStart.toUtc(),
      );

  Future<void> pump(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) => pumpApp(
    tester,
    auth: auth,
    crew: crew,
    events: events,
    groups: groups,
    online: online,
    savedGroups: savedGroups,
    phone: phone,
    textScale: textScale,
  );
}

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(AppShell)));

GoRouter routerOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(AppShell)));

/// The pill in the top bar of the tab on screen.
Finder get pill => find.byType(GroupSelectorPill).hitTestable();

/// Opens the selector's menu from the tab on screen.
Future<void> openMenu(WidgetTester tester) async {
  await tester.tap(pill);
  await tester.pumpAndSettle();
}

/// Text inside the open menu.
Finder inMenu(Finder finder) =>
    find.descendant(of: find.byType(GroupSelectorMenu), matching: finder);

/// A widget's text, for matching a part of it.
Finder textStarting(String start) => find.byWidgetPredicate(
  (w) => w is Text && (w.data ?? '').startsWith(start),
);
