import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/money/pass_charge.dart';
import 'package:rounds/features/money/pay_links.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';

import '../../board_shots/board_world.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/fake_money_repository.dart';
import '../../support/fake_time_zone.dart';
import '../money_tab/money_test_kit.dart' show paidBy;

/// The pass's cost of [passCostWorld].
const passCostId = 'pass-cost';

/// What Apple charged Sam for: a year, on Jan 9, 2027.
final passCharge = PassCharge(
  plan: PassPlan.yearly,
  chargedAt: FakeTimeZone.central.momentAt(
    CalendarDay(2027, 1, 9),
    const ClockTime(9, 30),
  ),
);

/// Everyone's share of $24.99 between seven.
final evenShares = {for (final person in testPeople) person.id: 357};

/// The split's boards (V2PlusMoney and the rest): Monday, Jan 11, 2027, Sam
/// has split The Usuals' year of Rounds+ between all seven, Jordan and
/// Taylor have paid, and Game night's pizza and Friendsgiving's groceries
/// are paid up. [me] is signed in, Sam unless said.
///
/// With [hasPlus] false, the group's Rounds+ has ended since.
BoardWorld passCostWorld({
  TestPerson? me,
  bool hasPlus = true,
  bool eventCosts = true,
  Map<String, int>? shares,
  PassCharge? charge,
  List<TestPerson>? paid,
}) {
  final world = BoardWorld(me: me, events: false, money: false);
  world.clock.current = FakeTimeZone.central.momentAt(
    CalendarDay(2027, 1, 11),
    const ClockTime(12, 0),
  );
  if (hasPlus) world.groupLimits.limits = fakePlusGroupLimits;
  final now = world.clock.now().toUtc();
  final money = world.money;
  money.putPayLinks(
    sam.id,
    const PayLinks(venmo: 'sam-r', cashApp: 'samr', zelle: null),
  );
  if (eventCosts) {
    for (final (id, title, note, payer, cents, daysAgo) in [
      ('pizza', 'Game night', 'Pizza', sam, 4800, 9),
      ('groceries', 'Friendsgiving', 'Groceries', jordan, 9600, 44),
    ]) {
      var cost = money.split(
        id: id,
        eventId: id,
        eventTitle: title,
        payerId: payer.id,
        amountCents: cents,
        note: note,
        people: [for (final person in testPeople.take(6)) person.id],
        createdAt: now.subtract(Duration(days: daysAgo)),
      );
      for (final person in testPeople.take(6)) {
        if (person != payer) cost = paidBy(cost, person.id);
      }
      money.put(cost);
    }
  }
  var cost = money.splitPass(
    id: passCostId,
    groupId: world.groupId,
    buyerId: sam.id,
    shares: shares ?? evenShares,
    charge: charge ?? passCharge,
    createdAt: now.subtract(const Duration(minutes: 2)),
  );
  for (final person in paid ?? [jordan, taylor]) {
    cost = paidBy(cost, person.id);
  }
  money.put(cost);
  return world;
}

/// The split's row in Alex's bell, two minutes old.
InboxItem passSplitRow(BoardWorld world, {int people = 7, int cents = 357}) =>
    InboxItem(
      id: 'split',
      kind: PushKind.passSplit,
      actorId: sam.id,
      actorName: sam.firstName,
      title: '',
      shareCents: cents,
      peopleCount: people,
      groupId: world.groupId,
      groupName: 'The Usuals',
      createdAt: world.clock.now().toUtc().subtract(const Duration(minutes: 2)),
    );

/// No screen may show the note the server writes on a pass's cost.
void expectNoStandInNote() => expect(
  find.textContaining(FakeMoneyRepository.passNote, findRichText: true),
  findsNothing,
);
