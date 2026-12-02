// What the tests of Home's Balances share: MvpHome's events and money for
// Sam, and ways to find the section and its rows.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/home_balances.dart';

import '../../support/app_harness.dart';
import '../../support/fake_online_status.dart';
import '../../support/fake_time_zone.dart';
import '../events/events_support.dart';
import '../money_tab/money_test_kit.dart' show HeldMoney;
import 'home_support.dart';

/// Sam's Home with Friendsgiving as Up next and Pizza + Mario Kart under
/// Coming up; or, with [allOver], only an event that is over.
EventsWorld balancesWorld({bool allOver = false}) {
  final world = EventsWorld.of(sam, [sam, jordan, alex, riley]);
  if (allOver) {
    world.add('Last night', central(const CalendarDay(2026, 11, 27), 20));
  } else {
    world
      ..add(
        'Friendsgiving',
        central(saturday, 17),
        place: 'Jordan’s place',
        answers: {sam: RsvpResponse.going},
      )
      ..add('Pizza + Mario Kart', central(december(3), 19), place: 'Sam’s');
  }
  return world;
}

/// Money for Sam on [world]'s clock.
HeldMoney moneyOf(EventsWorld world) =>
    HeldMoney(me: () => world.auth.current?.id, now: world.clock.now);

/// MvpHome's balances for Sam: Sam owes Jordan $18 for the Cabin weekend;
/// Alex owes Sam $12 for Pizza night.
void seedMvpHome(HeldMoney money, EventsWorld world) {
  final now = world.clock.now().toUtc();
  money.split(
    id: 'cabin',
    eventId: 'cabin-weekend',
    eventTitle: 'Cabin weekend',
    payerId: jordan.id,
    amountCents: 10800,
    note: 'Cabin + groceries',
    people: [for (final p in testPeople.take(6)) p.id],
    createdAt: now.subtract(const Duration(days: 1)),
  );
  money.split(
    id: 'pizza',
    eventId: 'pizza-night',
    eventTitle: 'Pizza night',
    payerId: sam.id,
    amountCents: 2400,
    note: 'Pizza',
    people: [sam.id, alex.id],
    createdAt: now.subtract(const Duration(days: 2)),
  );
}

/// Pumps [world] with [money] on [phone] at [textScale], on Home.
Future<void> pumpHome(
  WidgetTester tester,
  EventsWorld world,
  HeldMoney money, {
  FakeOnlineStatus? online,
  Phone phone = everydayPhone,
  double textScale = 1,
  bool settle = true,
}) => pumpApp(
  tester,
  auth: world.auth,
  crew: world.crew,
  events: world.events,
  clock: world.clock,
  timeZone: FakeTimeZone.central,
  money: money,
  online: online,
  phone: phone,
  textScale: textScale,
  settle: settle,
);

/// Home's Balances section.
Finder get balances => find.byType(HomeBalances);

/// The balance row on Home titled [title].
Finder homeRow(String title) => find.descendant(
  of: balances,
  matching: find.widgetWithText(BalanceRow, title),
);

/// [finder] inside [row].
Finder inRow(Finder row, Finder finder) =>
    find.descendant(of: row, matching: finder);

/// The titles of Balances' rows, top to bottom.
List<String> rowTitles(WidgetTester tester) => [
  for (final row in tester.widgetList<BalanceRow>(
    find.descendant(of: balances, matching: find.byType(BalanceRow)),
  ))
    row.title,
];
