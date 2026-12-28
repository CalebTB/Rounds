// Rounds+ piece 3 · Part M: a pass's cost in Money, for whoever bought it
// and for a member; the cost opened, for both; Settle up; and the split's
// row in the bell. The boards' Casey row ("added Ice to the bring list")
// is no kind the bell has, and is left out.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/inbox/inbox_item.dart';

import '../features/inbox/inbox_test_kit.dart' show openInbox;
import '../features/money/pass_cost_kit.dart';
import '../support/fake_time_zone.dart';
import 'board_shot.dart';
import 'board_world.dart';
import 'sprint_08_crew_shots.dart' show goIn;

/// The split's world, for Alex unless [buyer], at [path] in Money.
Future<void> _at(WidgetTester tester, String path, {bool buyer = false}) async {
  await passCostWorld(me: buyer ? sam : alex).pump(tester);
  await goIn(tester, path);
}

final _cost = AppRoutes.expenseOn(AppRoutes.money, passCostId);

/// Alex's bell: Sam's split and Morgan's invite to Game night, both new and
/// waiting on Alex; then Jordan moving it yesterday, and Riley paying back
/// $12 on Monday last.
Future<void> _inbox(WidgetTester tester) async {
  final world = passCostWorld(me: alex);
  final now = world.clock.now().toUtc();
  final start = StartsAt(
    FakeTimeZone.central.momentAt(
      CalendarDay(2027, 1, 14),
      const ClockTime(19, 0),
    ),
  );
  final gameNight = world.add('Game night', start, host: morgan);
  InboxItem row(
    String id,
    PushKind kind,
    ({String id, String name}) actor,
    Duration ago, {
    String? eventId,
    Set<InboxChange> changed = const {},
    int? amountCents,
    InboxPaidBy? paidBy,
  }) => InboxItem(
    id: id,
    kind: kind,
    eventId: eventId,
    actorId: actor.id,
    actorName: actor.name,
    title: eventId == null ? '' : 'Game night',
    start: eventId == null ? null : start,
    timeZone: 'America/Chicago',
    changed: changed,
    amountCents: amountCents,
    paidBy: paidBy,
    groupId: world.groupId,
    groupName: 'The Usuals',
    createdAt: now.subtract(ago),
  );
  world.inbox.items.addAll([
    passSplitRow(world),
    row(
      'invite',
      PushKind.eventNew,
      (id: morgan.id, name: morgan.firstName),
      const Duration(hours: 2),
      eventId: gameNight,
    ),
    row(
      'moved',
      PushKind.eventChanged,
      (id: jordan.id, name: jordan.firstName),
      const Duration(days: 1),
      eventId: gameNight,
      changed: const {InboxChange.time},
    ),
    row(
      'paid',
      PushKind.balancePaid,
      (id: riley.id, name: riley.firstName),
      const Duration(days: 5),
      amountCents: 1200,
      paidBy: InboxPaidBy.debtor,
    ),
  ]);
  world.inbox.seenAt = now.subtract(const Duration(hours: 6));
  world.inbox.waitingRsvp.add(gameNight);
  await world.pump(tester);
  await openInbox(tester);
}

final plus3MoneyShots = [
  BoardShot(
    board: 'V2PlusMoney',
    dark: 'DarkV2PlusMoney',
    open: (tester) => _at(tester, AppRoutes.money, buyer: true),
  ),
  BoardShot(
    board: 'V2PlusMoneyMember',
    dark: 'DarkV2PlusMoneyMember',
    open: (tester) => _at(tester, AppRoutes.money),
  ),
  BoardShot(
    board: 'V2PlusCost',
    dark: 'DarkV2PlusCost',
    open: (tester) => _at(tester, _cost, buyer: true),
  ),
  BoardShot(
    board: 'V2PlusCostMember',
    dark: 'DarkV2PlusCostMember',
    open: (tester) => _at(tester, _cost),
  ),
  BoardShot(
    board: 'V2PlusSettle',
    dark: 'DarkV2PlusSettle',
    open: (tester) => _at(tester, AppRoutes.settleOn(AppRoutes.money, sam.id)),
  ),
  BoardShot(board: 'V2PlusInbox', dark: 'DarkV2PlusInbox', open: _inbox),
];
