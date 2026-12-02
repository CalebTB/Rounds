import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/money/pay_links.dart';
import 'package:rounds/features/settle/balance_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_link_opener.dart';
import '../../support/fake_money_repository.dart';
import '../../support/fake_online_status.dart';

/// The test people the settle tests use: Sam is signed in, Jordan paid
/// for the cabin, Sam paid for the pizza.
final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final riley = testPeople[3];
final casey = testPeople[4];
final morgan = testPeople[5];

/// Jordan's links, as MvpSettle draws them.
const jordanLinks = PayLinks(
  venmo: 'jordan-k',
  cashApp: 'jordank',
  zelle: 'jordan@example.com',
);

/// Money as the boards draw it, for Sam: Sam owes Jordan $18 for "Cabin +
/// groceries" on Cabin weekend ($108 split 6 ways), and is owed $12 by
/// Alex for "Pizza" on Pizza night ($48 split 4 ways). Jordan gave all
/// three pay links.
FakeMoneyRepository boardsMoney(FakeAuth auth) {
  final money = FakeMoneyRepository(
    me: () => auth.current?.id,
    now: FakeClock(testToday).now,
  );
  money.split(
    id: 'cabin',
    eventId: 'ev-cabin',
    eventTitle: 'Cabin weekend',
    payerId: jordan.id,
    amountCents: 10800,
    note: 'Cabin + groceries',
    people: [jordan.id, sam.id, alex.id, riley.id, casey.id, morgan.id],
  );
  money.split(
    id: 'pizza',
    eventId: 'ev-pizza',
    eventTitle: 'Pizza night',
    payerId: sam.id,
    amountCents: 4800,
    note: 'Pizza',
    people: [sam.id, alex.id, riley.id, casey.id],
  );
  money.putPayLinks(jordan.id, jordanLinks);
  return money;
}

/// Pumps the app signed in as Sam on [money] (the boards' by default),
/// then opens Settle up with [personId] inside [tab].
Future<FakeMoneyRepository> openSettle(
  WidgetTester tester, {
  FakeMoneyRepository? money,
  String? personId,
  String tab = AppRoutes.money,
  bool owed = false,
  FakeLinkOpener? links,
  FakeOnlineStatus? online,
  Phone phone = everydayPhone,
  double textScale = 1,
  bool settle = true,
}) async {
  final auth = FakeAuth.signedInAs(sam);
  final theMoney = money ?? boardsMoney(auth);
  await pumpApp(
    tester,
    auth: auth,
    money: theMoney,
    links: links,
    online: online,
    phone: phone,
    textScale: textScale,
  );
  final who = personId ?? (owed ? alex.id : jordan.id);
  GoRouter.of(
    tester.element(find.byType(AppTabBar)),
  ).go(owed ? AppRoutes.owedOn(tab, who) : AppRoutes.settleOn(tab, who));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return theMoney;
}

/// [finder] on Settle up or Owed to you only.
Finder onBalance(Finder finder) =>
    find.descendant(of: find.byType(BalanceScreen), matching: finder);

/// The button labelled [label] on the screen. A button that can load lays
/// out both its faces, so its words are found twice: this is the one
/// button.
Finder button(String label) =>
    onBalance(find.widgetWithText(AppButton, label)).first;

/// Whether [label]'s button can be tapped.
bool tappable(WidgetTester tester, String label) =>
    tester.widget<AppButton>(button(label)).onPressed != null;

/// Taps [label]'s button, scrolling to it first.
Future<void> tapButton(WidgetTester tester, String label) async {
  await tester.ensureVisible(button(label));
  await tester.pumpAndSettle();
  await tester.tap(button(label));
}

/// Waits for [message]'s toast to have come in and checks it is there.
Future<void> seeToast(WidgetTester tester, String message) async {
  await tester.pump();
  await tester.pump(AppDurations.durationBase);
  await tester.pump(AppDurations.durationBase);
  expect(find.text(message), findsOneWidget);
}

/// What reached the phone's clipboard, and its haptics.
class PhoneChannel {
  PhoneChannel(WidgetTester tester) {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      if (call.method == 'HapticFeedback.vibrate') {
        haptics.add(call.arguments as String?);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
  }

  final copied = <String>[];
  final haptics = <String?>[];
}
