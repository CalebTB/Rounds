// Settle up (MvpSettle, MvpSettleZelle, MvpSettlePaid): what Sam owes
// Jordan, Jordan's pay links, Mark as paid with its Paid state and Undo,
// and its loading, couldn't load, offline, nothing-owed and long states.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/money/money_scope.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/money/balance_side.dart';
import 'package:rounds/features/money/money_repository.dart';
import 'package:rounds/features/money/pay_links.dart';
import 'package:rounds/features/settle/settle_skeleton.dart';

import '../../support/fake_money_repository.dart';
import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_link_opener.dart';
import '../../support/fake_online_status.dart';
import 'settle_test_kit.dart';

void main() {
  testWidgets('MvpSettle: what you owe Jordan, the share, the links and the '
      'line, back reading Money', (tester) async {
    await openSettle(tester);

    expect(onBalance(find.byType(TopBarBack)), findsOneWidget);
    expect(topBarText(strings.tabMoney), findsOneWidget);
    expect(onBalance(find.text('You owe Jordan')), findsOneWidget);
    expect(onBalance(find.text(r'$18')), findsNWidgets(2));
    expect(onBalance(find.text('Cabin + groceries')), findsOneWidget);
    expect(
      onBalance(find.text(r'Cabin weekend · $108 split 6 ways')),
      findsOneWidget,
    );
    expect(onBalance(find.text('PAY JORDAN WITH')), findsOneWidget);
    expect(onBalance(find.text('Venmo')), findsOneWidget);
    expect(onBalance(find.text('@jordan-k')), findsOneWidget);
    expect(onBalance(find.text('Cash App')), findsOneWidget);
    expect(onBalance(find.text(r'$jordank')), findsOneWidget);
    expect(onBalance(find.text('Zelle')), findsOneWidget);
    expect(onBalance(find.text('jordan@example.com')), findsOneWidget);
    expect(button(strings.settleMarkPaid), findsOneWidget);
    expect(
      onBalance(
        find.text(
          r'Venmo and Cash App open with $18 filled in. Come back and mark '
          'it paid so Jordan knows. ${AppConfig.appName} never touches the '
          'money.',
        ),
      ),
      findsOneWidget,
    );
    // The pizza Alex owes Sam is Owed to you's, not here.
    expect(onBalance(find.text('Pizza')), findsNothing);
  });

  testWidgets('back reads the tab it was opened from', (tester) async {
    await openSettle(tester, tab: AppRoutes.home);
    expect(topBarText(strings.tabHome), findsOneWidget);
  });

  testWidgets('Open opens Venmo and Cash App with Jordan and the amount', (
    tester,
  ) async {
    final links = FakeLinkOpener();
    await openSettle(tester, links: links);

    final opens = onBalance(
      find.widgetWithText(AppButton, strings.settlePayOpen),
    );
    expect(opens, findsNWidgets(2));
    for (var i = 0; i < 2; i++) {
      await tester.ensureVisible(opens.at(i));
      await tester.pumpAndSettle();
      await tester.tap(opens.at(i));
      await tester.pumpAndSettle();
    }

    expect(links.opened, [
      jordanLinks.venmoPayLink(1800, 'Cabin + groceries'),
      jordanLinks.cashAppPayLink(1800),
    ]);
    expect(links.opened.first.toString(), contains('amount=18'));
    expect(links.opened.last.toString(), endsWith(r'/$jordank/18'));
  });

  testWidgets(
    'a link the phone could not open says so, and Retry tries again',
    (tester) async {
      final links = FakeLinkOpener()..opens = false;
      await openSettle(tester, links: links);

      await tapButton(tester, strings.settlePayOpen);
      await seeToast(tester, strings.settlePayOpenFailed('Venmo'));
      await tester.tap(find.text(strings.errorStateRetry));
      await tester.pumpAndSettle();
      expect(links.opened, hasLength(2));
    },
  );

  testWidgets('MvpSettleZelle: Copy puts the handle on the clipboard and says '
      'what to send', (tester) async {
    final phone = PhoneChannel(tester);
    await openSettle(tester);

    await tapButton(tester, strings.settlePayCopy);
    await seeToast(tester, r'Copied. Send Jordan $18 from your bank app.');
    expect(phone.copied, ['jordan@example.com']);
    await tester.pumpAndSettle();
  });

  testWidgets('MvpMemberNoPay: with no links, one line in their place, and '
      'Mark as paid still works', (tester) async {
    final auth = FakeAuth.signedInAs(sam);
    final money = boardsMoney(auth)..putPayLinks(jordan.id, const PayLinks());
    await openSettle(tester, money: money);

    expect(onBalance(find.text(strings.settleNoPayLinks)), findsOneWidget);
    expect(
      onBalance(find.text('Jordan can add them in their profile.')),
      findsOneWidget,
    );
    expect(onBalance(find.text('Venmo')), findsNothing);
    expect(
      onBalance(
        find.text(
          'Pay Jordan your own way, then mark it paid so they know. '
          '${AppConfig.appName} never touches the money.',
        ),
      ),
      findsOneWidget,
    );
    expect(tappable(tester, strings.settleMarkPaid), isTrue);
  });

  testWidgets('only the links given show, and the line names the one that '
      'opens', (tester) async {
    final auth = FakeAuth.signedInAs(sam);
    final money = boardsMoney(auth)
      ..putPayLinks(jordan.id, const PayLinks(venmo: 'jordan-k'));
    await openSettle(tester, money: money);

    expect(onBalance(find.text('Venmo')), findsOneWidget);
    expect(onBalance(find.text('Cash App')), findsNothing);
    expect(onBalance(find.text('Zelle')), findsNothing);
    expect(
      onBalance(find.textContaining(r'Venmo opens with $18 filled in.')),
      findsOneWidget,
    );
  });

  testWidgets('MvpSettlePaid: Mark as paid ends on all square, Done goes '
      'back, and Undo puts the share back', (tester) async {
    final phone = PhoneChannel(tester);
    final money = await openSettle(tester);

    await tapButton(tester, strings.settleMarkPaid);
    await tester.pumpAndSettle();

    expect(money.marks.single.personId, jordan.id);
    expect(money.marks.single.side, BalanceSide.youOwe);
    expect(
      onBalance(find.text('You and Jordan are all square')),
      findsOneWidget,
    );
    expect(
      onBalance(
        find.text(
          r'$18 for Cabin weekend, marked paid just now. Jordan has been '
          'told.',
        ),
      ),
      findsOneWidget,
    );
    expect(phone.haptics, contains('HapticFeedbackType.successNotification'));

    await tapButton(tester, strings.settleUndo);
    await tester.pumpAndSettle();
    expect(money.undone.single, money.marks.single);
    expect(onBalance(find.text('You owe Jordan')), findsOneWidget);
    expect(onBalance(find.text('Cabin + groceries')), findsOneWidget);

    await tapButton(tester, strings.settleMarkPaid);
    await tester.pumpAndSettle();
    await tapButton(tester, strings.settleDone);
    await tester.pumpAndSettle();
    expect(onBalance(find.text('You and Jordan are all square')), findsNothing);
  });

  testWidgets('several shares: one mark clears them all, and the line names '
      'both events', (tester) async {
    final auth = FakeAuth.signedInAs(sam);
    final money = boardsMoney(auth);
    money.split(
      id: 'bowling',
      eventId: 'ev-bowling',
      eventTitle: 'Bowling',
      payerId: jordan.id,
      amountCents: 2000,
      note: 'Lanes',
      people: [jordan.id, sam.id],
      createdAt: DateTime.utc(2026, 11, 29),
    );
    final links = FakeLinkOpener();
    await openSettle(tester, money: money, links: links);

    expect(onBalance(find.text(r'$28')), findsOneWidget);
    expect(onBalance(find.text(r'Bowling · $20 split 2 ways')), findsOneWidget);
    await tapButton(tester, strings.settlePayOpen);
    await tester.pumpAndSettle();
    expect(
      links.opened.single,
      jordanLinks.venmoPayLink(2800, 'Lanes, Cabin + groceries'),
    );

    await tapButton(tester, strings.settleMarkPaid);
    await tester.pumpAndSettle();
    expect(money.marks.single.shareCount, 2);
    expect(
      onBalance(
        find.text(
          r'$28 for Bowling and Cabin weekend, marked paid just now. Jordan '
          'has been told.',
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Mark as paid takes the loader once it is slow', (tester) async {
    final money = await openSettle(tester);
    money.hold = Completer<void>();

    await tapButton(tester, strings.settleMarkPaid);
    await tester.pump();
    AppButton marking() =>
        tester.widget<AppButton>(button(strings.settleMarkPaid));
    expect(marking().loading, isFalse);
    await tester.pump(LoadingTiming.quietFor + AppDurations.durationFast);
    expect(marking().loading, isTrue);

    money.hold!.complete();
    money.hold = null;
    await tester.pumpAndSettle();
    expect(
      onBalance(find.text('You and Jordan are all square')),
      findsOneWidget,
    );
  });

  testWidgets('a mark that fails says so, and Retry marks it', (tester) async {
    final money = await openSettle(tester);
    money.failure = MoneyFailureKind.offline;

    await tapButton(tester, strings.settleMarkPaid);
    await seeToast(tester, strings.settleMarkFailed);
    expect(onBalance(find.text('You owe Jordan')), findsOneWidget);

    money.failure = null;
    await tester.tap(find.text(strings.errorStateRetry));
    await tester.pumpAndSettle();
    expect(money.marks, hasLength(1));
    expect(
      onBalance(find.text('You and Jordan are all square')),
      findsOneWidget,
    );
  });

  testWidgets('marked by Jordan meanwhile: all square, not an empty list', (
    tester,
  ) async {
    final money = await openSettle(tester);
    // Jordan marks it on their phone; the change is heard live.
    await money.markPaid(
      jordan.id,
      BalanceSide.youOwe,
      MoneyScope.group(seedGroup),
    );
    money.emitChange();
    await tester.pumpAndSettle();

    expect(onBalance(find.text('You owe Jordan')), findsNothing);
    expect(
      onBalance(find.text('You and Jordan are all square')),
      findsOneWidget,
    );
    expect(
      onBalance(find.text(strings.settleNothingLine('Jordan'))),
      findsOneWidget,
    );
    expect(
      onBalance(find.widgetWithText(AppButton, strings.settleUndo)),
      findsNothing,
    );
  });

  testWidgets('loading shows the skeleton after the quiet wait, then the '
      'page', (tester) async {
    final auth = FakeAuth.signedInAs(sam);
    final money = boardsMoney(auth)..hold = Completer<void>();
    await openSettle(tester, money: money, settle: false);

    await tester.pump(LoadingTiming.quietFor + AppDurations.durationFast);
    expect(onBalance(find.byType(SettleSkeleton)), findsOneWidget);
    expect(onBalance(find.text('You owe Jordan')), findsNothing);

    money.hold!.complete();
    money.hold = null;
    await tester.pumpAndSettle();
    expect(onBalance(find.byType(SettleSkeleton)), findsNothing);
    expect(onBalance(find.text('You owe Jordan')), findsOneWidget);
  });

  testWidgets("couldn't load: the error state, and Try again loads it", (
    tester,
  ) async {
    final auth = FakeAuth.signedInAs(sam);
    final money = boardsMoney(auth)..failure = MoneyFailureKind.offline;
    await openSettle(tester, money: money);

    expect(onBalance(find.text(strings.settleLoadFailedTitle)), findsOneWidget);
    money.failure = null;
    await tester.tap(onBalance(find.text(strings.errorStateTryAgain)));
    await tester.pumpAndSettle();
    expect(onBalance(find.text('You owe Jordan')), findsOneWidget);
  });

  testWidgets('offline: the banner, and Open, Copy and Mark as paid are off', (
    tester,
  ) async {
    final links = FakeLinkOpener();
    await openSettle(
      tester,
      links: links,
      online: FakeOnlineStatus(online: false),
    );

    expect(onBalance(find.byType(OfflineBanner)), findsOneWidget);
    expect(onBalance(find.text(strings.settleOfflineDetail)), findsOneWidget);
    expect(tappable(tester, strings.settleMarkPaid), isFalse);
    expect(tappable(tester, strings.settlePayOpen), isFalse);
    expect(tappable(tester, strings.settlePayCopy), isFalse);
    await tester.tap(button(strings.settlePayOpen), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(links.opened, isEmpty);
  });

  testWidgets('long content: many shares scroll, Mark as paid reachable', (
    tester,
  ) async {
    final auth = FakeAuth.signedInAs(sam);
    final money = boardsMoney(auth);
    for (var i = 0; i < 12; i++) {
      money.split(
        id: 'extra-$i',
        eventId: 'ev-$i',
        eventTitle: 'A very long event title for the weekend away number $i',
        payerId: jordan.id,
        amountCents: 1000 + i,
        note: 'Groceries, gas, firewood and the boat rental deposit $i',
        people: [jordan.id, sam.id],
      );
    }
    await openSettle(tester, money: money);

    await tester.ensureVisible(button(strings.settleMarkPaid));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tappable(tester, strings.settleMarkPaid), isTrue);
  });
}
