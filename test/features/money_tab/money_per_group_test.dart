// Money per group (Sprint 16): the Money tab and Home's Balances show
// only the selected group's balances, and switching group changes them;
// Mark as paid, its Undo and Nudge each send the selected group.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_shell.dart';
import 'package:rounds/core/navigation/group_landing.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/home/home_balances.dart';
import 'package:rounds/features/money/balance_side.dart';
import 'package:rounds/features/money/money_nudge_controller.dart';
import 'package:rounds/features/money/money_providers.dart';
import 'package:rounds/features/settle/mark_paid_controller.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_last_group_store.dart';
import '../../support/fake_money_repository.dart';
import 'money_test_kit.dart';

final _sam = testPeople[0];
final _jordan = testPeople[1];
final _alex = testPeople[2];

/// Sam in The Usuals (selected) and Climbers. In The Usuals Sam owes
/// Jordan $18 for dinner; in Climbers Alex owes Sam $12 for the rope.
class TwoGroupsMoney {
  TwoGroupsMoney() {
    final people = [_sam.id, _jordan.id, _alex.id];
    crew = FakeCrewRepository(caller: () => auth.current?.id);
    usuals = crew.addGroup(name: 'The Usuals', members: people);
    climbers = crew.addGroup(name: 'Climbers', members: people);
    events = FakeEventsRepository.forCrew(crew, caller: () => auth.current?.id);
    final dinner = _event(usuals, 'Friendsgiving');
    final crag = _event(climbers, 'Crag day');
    money = moneyFor(() => auth.current?.id)
      ..eventGroups[dinner] = usuals
      ..eventGroups[crag] = climbers
      ..split(
        id: 'dinner',
        eventId: dinner,
        eventTitle: 'Friendsgiving',
        payerId: _jordan.id,
        amountCents: 3600,
        note: 'Turkey',
        people: [_jordan.id, _sam.id],
      )
      ..split(
        id: 'rope',
        eventId: crag,
        eventTitle: 'Crag day',
        payerId: _sam.id,
        amountCents: 2400,
        note: 'Rope',
        people: [_sam.id, _alex.id],
      );
  }

  final auth = FakeAuth.signedInAs(_sam);
  final lastGroup = FakeLastGroupStore();
  late final FakeCrewRepository crew;
  late final FakeEventsRepository events;
  late final HeldMoney money;
  late final String usuals;
  late final String climbers;

  String _event(String groupId, String title) => events.addEvent(
    groupId: groupId,
    creatorId: _jordan.id,
    title: title,
    start: StartsAt(testToday.add(const Duration(days: 3))),
  );

  Future<void> pump(WidgetTester tester) => pumpApp(
    tester,
    auth: auth,
    crew: crew,
    events: events,
    money: money,
    lastGroup: lastGroup,
  );

  Future<void> select(WidgetTester tester, String groupId) async {
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AppShell)),
    );
    selectGroup(container.read, groupId);
    await tester.pumpAndSettle();
    expect(container.read(currentGroupIdProvider), groupId);
  }
}

Finder _onHome(Finder finder) =>
    find.descendant(of: find.byType(HomeBalances), matching: finder);

/// A container with [money] and [groupId] selected, for the controllers:
/// in no one-off (Sprint 17), so money is the group's.
ProviderContainer _containerIn(FakeMoneyRepository money, String groupId) {
  final container = ProviderContainer(
    overrides: [
      // Sam is signed in: what the app keeps of the nudges is Sam's.
      authServiceProvider.overrideWithValue(FakeAuth.signedInAs(_sam)),
      moneyRepositoryProvider.overrideWithValue(money),
      currentGroupIdProvider.overrideWithValue(groupId),
      currentOneOffIdProvider.overrideWithValue(null),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  testWidgets('the Money tab shows only the selected group\'s balances, and '
      'switching group changes them', (tester) async {
    final world = TwoGroupsMoney();
    await world.pump(tester);
    await openMoney(tester);
    expect(onMoney(find.text(r'$18')), findsWidgets);
    expect(onMoney(find.text(r'$12')), findsNothing);
    expect(world.money.groupsAsked.toSet(), {world.usuals});

    await world.select(tester, world.climbers);
    await openMoney(tester);
    expect(onMoney(find.text(r'$12')), findsWidgets);
    expect(onMoney(find.text(r'$18')), findsNothing);
    expect(world.money.groupsAsked.last, world.climbers);
  });

  testWidgets('Home\'s Balances show only the selected group\'s, and '
      'switching group changes them', (tester) async {
    final world = TwoGroupsMoney();
    await world.pump(tester);
    expect(_onHome(find.text('You owe Jordan')), findsOneWidget);
    expect(_onHome(find.text('Alex owes you')), findsNothing);

    await world.select(tester, world.climbers);
    expect(_onHome(find.text('Alex owes you')), findsOneWidget);
    expect(_onHome(find.text('You owe Jordan')), findsNothing);
  });

  test('Mark as paid and its Undo send the selected group', () async {
    final world = TwoGroupsMoney();
    final container = _containerIn(world.money, world.climbers);
    final key = (personId: _alex.id, side: BalanceSide.owedToYou);
    final keep = container.listen(markPaidProvider(key), (_, _) {});
    addTearDown(keep.close);
    final controller = container.read(markPaidProvider(key).notifier);

    expect(await controller.mark(), PaidOutcome.done);
    expect(world.money.marks.single.groupId, world.climbers);
    expect(await controller.undo(), PaidOutcome.done);
    expect(world.money.undone.single.groupId, world.climbers);
    expect(world.money.groupsAsked, everyElement(world.climbers));
  });

  test('Mark as paid in a group with nothing between them marks nothing in '
      'another group', () async {
    final world = TwoGroupsMoney();
    final container = _containerIn(world.money, world.usuals);
    final key = (personId: _alex.id, side: BalanceSide.owedToYou);
    final keep = container.listen(markPaidProvider(key), (_, _) {});
    addTearDown(keep.close);

    expect(
      await container.read(markPaidProvider(key).notifier).mark(),
      PaidOutcome.stale,
    );
    expect(world.money.marks, isEmpty);
    expect(world.money.stored('rope')!.shareOf(_alex.id)!.paid, isFalse);
  });

  test('Nudge sends the selected group', () async {
    final world = TwoGroupsMoney();
    final container = _containerIn(world.money, world.climbers);

    expect(
      await container.read(moneyNudgesProvider.notifier).send(_alex.id),
      isNull,
    );
    expect(world.money.nudged, [_alex.id]);
    expect(world.money.nudgedIn, [world.climbers]);
  });
}
