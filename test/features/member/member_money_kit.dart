// What the tests of a member's money share (MvpMember, MvpMemberNoPay):
// money for Sam with Jordan, and ways to find its parts.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/money/pay_links.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_link_opener.dart';
import '../../support/fake_member_actions.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_online_status.dart';
import '../../support/fake_time_zone.dart';
import '../money_tab/money_test_kit.dart' show HeldMoney;
import 'member_test_kit.dart';

/// Jordan's pay links on MvpMember.
const jordanLinks = PayLinks(
  venmo: 'jordan-k',
  cashApp: 'jordank',
  zelle: 'jordan@example.com',
);

/// Money for Sam on the tests' day, with nothing in it.
HeldMoney moneyForSam(FakeAuth auth) =>
    HeldMoney(me: () => auth.current?.id, now: () => testToday);

/// MvpMember's balance: Sam owes Jordan $18 for the Cabin weekend.
void seedYouOweJordan(HeldMoney money) => money.split(
  id: 'cabin',
  eventId: 'cabin-weekend',
  eventTitle: 'Cabin weekend',
  payerId: jordan.id,
  amountCents: 10800,
  note: 'Cabin + groceries',
  people: [for (final person in testPeople.take(6)) person.id],
  createdAt: testToday.subtract(const Duration(days: 1)).toUtc(),
);

/// Jordan owes Sam $15 for wine at Friendsgiving.
void seedJordanOwesYou(HeldMoney money) => money.split(
  id: 'wine',
  eventId: 'friendsgiving',
  eventTitle: 'Friendsgiving',
  payerId: sam.id,
  amountCents: 3000,
  note: 'Wine',
  people: [sam.id, jordan.id],
  createdAt: testToday.toUtc(),
);

/// Sam's phone, on [phone] at [textScale], with [money].
Future<void> pumpSam(
  WidgetTester tester,
  FakeAuth auth,
  HeldMoney money, {
  FakeOnlineStatus? online,
  FakeBlocksRepository? blocks,
  FakeLinkOpener? links,
  Phone phone = everydayPhone,
  double textScale = 1,
}) {
  final clock = FakeClock(testToday);
  return pumpApp(
    tester,
    auth: auth,
    crew: FakeCrewRepository.allInOneGroup(
      caller: () => auth.current?.id,
      clock: clock,
    ),
    money: money,
    online: online,
    blocks: blocks,
    links: links,
    clock: clock,
    timeZone: FakeTimeZone.central,
    phone: phone,
    textScale: textScale,
  );
}

/// The row on the profile titled [title].
Finder memberRow(String title) =>
    onMember(find.widgetWithText(BalanceRow, title));

/// [finder] inside [of].
Finder inside(Finder of, Finder finder) =>
    find.descendant(of: of, matching: finder);

/// The titles of "Between you two"'s balance rows, top to bottom.
List<String> memberRowTitles(WidgetTester tester) => [
  for (final row in tester.widgetList<BalanceRow>(
    onMember(find.byType(BalanceRow)),
  ))
    row.title,
];
