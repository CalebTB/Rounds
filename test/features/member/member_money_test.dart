// A member's pay links and the balance between you two (MvpMember,
// MvpMemberNoPay; Sprint 10): "Pay Jordan" with Open and Copy, no amount
// filled in; "Between you two" with Pay or Nudge, both ways at once, or
// All square; Pay opening Settle up, Nudge sending at once, and a row
// opening Settle up or Owed to you in Crew; blocked; offline, with the line that
// says why; loading, couldn't load, live, and Reduce Motion. On
// fake repositories through the real app.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/money/money_scope.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/member/member_skeleton.dart';
import 'package:rounds/features/member/member_square_row.dart';
import 'package:rounds/features/money/balance_side.dart';
import 'package:rounds/features/money/money_failure.dart';

import '../../support/fake_money_repository.dart';
import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_link_opener.dart';
import '../../support/fake_member_actions.dart';
import '../../support/fake_online_status.dart';
import '../../support/router_path.dart';
import 'member_money_kit.dart';
import 'member_test_kit.dart';

/// The button labelled [label] on the profile, the [index]th of them.
Finder buttonOnMember(String label, [int index = 0]) =>
    onMember(find.widgetWithText(AppButton, label)).at(index);

bool enabled(WidgetTester tester, Finder button) =>
    tester.widget<AppButton>(button).onPressed != null;

void main() {
  group('MvpMember', () {
    testWidgets('"Pay Jordan": Venmo and Cash App with Open, Zelle with '
        'Copy; "Between you two": "You owe Jordan · Cabin weekend · \$18 · '
        'Pay"', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final money = moneyForSam(auth)..putPayLinks(jordan.id, jordanLinks);
      seedYouOweJordan(money);
      await pumpSam(tester, auth, money);
      await openMember(tester, jordan.id);

      expect(onMember(find.text('PAY JORDAN')), findsOneWidget);
      expect(onMember(find.text('@jordan-k')), findsOneWidget);
      expect(onMember(find.text(r'$jordank')), findsOneWidget);
      expect(onMember(find.text('jordan@example.com')), findsOneWidget);
      expect(
        onMember(find.widgetWithText(AppButton, strings.settlePayOpen)),
        findsNWidgets(2),
      );
      expect(
        onMember(find.widgetWithText(AppButton, strings.settlePayCopy)),
        findsOneWidget,
      );
      expect(onMember(find.text('BETWEEN YOU TWO')), findsOneWidget);
      expect(memberRowTitles(tester), ['You owe Jordan']);
      final row = memberRow('You owe Jordan');
      expect(inside(row, find.text('Cabin weekend')), findsOneWidget);
      expect(inside(row, find.text(r'$18')), findsOneWidget);
      expect(
        inside(row, find.widgetWithText(AppButton, strings.moneyTabPay)),
        findsWidgets,
      );
      expect(onMember(find.byType(MemberSquareRow)), findsNothing);
      // "Between you two" is under "Pay Jordan".
      expect(
        tester.getRect(onMember(find.text('BETWEEN YOU TWO'))).top,
        greaterThan(tester.getRect(onMember(find.text('PAY JORDAN'))).bottom),
      );
    });

    testWidgets('Open opens their Venmo and Cash App with no amount filled '
        'in; Copy copies Zelle and says so', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final money = moneyForSam(auth)..putPayLinks(jordan.id, jordanLinks);
      seedYouOweJordan(money);
      final links = FakeLinkOpener();
      await pumpSam(tester, auth, money, links: links);
      await openMember(tester, jordan.id);

      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      for (var i = 0; i < 2; i++) {
        final open = buttonOnMember(strings.settlePayOpen, i);
        await tester.ensureVisible(open);
        await tester.pumpAndSettle();
        await tester.tap(open);
        await tester.pumpAndSettle();
      }
      expect(links.opened, [
        Uri.https('venmo.com', '/u/jordan-k'),
        Uri.https('cash.app', r'/$jordank'),
      ]);

      final copy = buttonOnMember(strings.settlePayCopy);
      await tester.ensureVisible(copy);
      await tester.pumpAndSettle();
      await tester.tap(copy);
      await seeToast(tester, strings.settleZelleCopiedPlain);
      expect(copied, 'jordan@example.com');
    });

    testWidgets('Pay opens Settle up in Crew, keeping the tab bar, and so '
        'does its row', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final money = moneyForSam(auth);
      seedYouOweJordan(money);
      await pumpSam(tester, auth, money);
      await openMember(tester, jordan.id);

      final pay = inside(
        memberRow('You owe Jordan'),
        find.widgetWithText(AppButton, strings.moneyTabPay),
      ).first;
      await tester.ensureVisible(pay);
      await tester.pumpAndSettle();
      await tester.tap(pay);
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.settleOn(AppRoutes.crew, jordan.id));
      expect(find.byType(AppTabBar), findsOneWidget);

      await openMember(tester, jordan.id);
      final words = inside(
        memberRow('You owe Jordan'),
        find.text('Cabin weekend'),
      );
      await tester.ensureVisible(words);
      await tester.pumpAndSettle();
      await tester.tap(words);
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.settleOn(AppRoutes.crew, jordan.id));
    });

    testWidgets('owed both ways: both rows, nothing netted; Nudge sends at '
        'once and its row opens Owed to you in Crew', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final money = moneyForSam(auth);
      seedYouOweJordan(money);
      seedJordanOwesYou(money);
      await pumpSam(tester, auth, money);
      await openMember(tester, jordan.id);

      expect(memberRowTitles(tester), ['You owe Jordan', 'Jordan owes you']);
      final owes = memberRow('Jordan owes you');
      expect(inside(owes, find.text('Friendsgiving')), findsOneWidget);
      expect(inside(owes, find.text(r'$15')), findsOneWidget);
      expect(tester.widget<BalanceRow>(owes).owedToYou, isTrue);

      final nudge = inside(owes, find.byType(NudgeButton));
      await tester.ensureVisible(nudge);
      await tester.pumpAndSettle();
      await tester.tap(nudge);
      await tester.pumpAndSettle();
      expect(money.nudged, [jordan.id]);
      expect(routerPath(tester), AppRoutes.crewMember(jordan.id));

      await tester.tap(inside(owes, find.text('Friendsgiving')));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.owedOn(AppRoutes.crew, jordan.id));
      expect(find.byType(AppTabBar), findsOneWidget);
    });

    testWidgets('blocked, their money shows as before (MvpMemberBlocked)', (
      tester,
    ) async {
      final auth = FakeAuth.signedInAs(sam);
      final money = moneyForSam(auth)..putPayLinks(jordan.id, jordanLinks);
      seedYouOweJordan(money);
      final blocks = FakeBlocksRepository()..addBlock(sam.id, jordan.id);
      await pumpSam(tester, auth, money, blocks: blocks);
      await openMember(tester, jordan.id);

      expect(
        onMember(find.text(strings.memberBlockedTitle('Jordan'))),
        findsOneWidget,
      );
      expect(onMember(find.text('PAY JORDAN')), findsOneWidget);
      expect(memberRowTitles(tester), ['You owe Jordan']);
    });
  });

  group('MvpMemberNoPay', () {
    testWidgets('no pay links says so in one line; nothing owed is All '
        'square', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final money = moneyForSam(auth);
      await pumpSam(tester, auth, money);
      await openMember(tester, alex.id);

      expect(onMember(find.text('PAY ALEX')), findsOneWidget);
      expect(onMember(find.text(strings.settleNoPayLinks)), findsOneWidget);
      expect(
        onMember(find.text(strings.settleNoPayLinksDetail('Alex'))),
        findsOneWidget,
      );
      expect(onMember(find.byType(MemberSquareRow)), findsOneWidget);
      expect(
        onMember(find.text(strings.memberMoneySquareTitle)),
        findsOneWidget,
      );
      expect(
        onMember(find.text(strings.memberMoneySquareMessage)),
        findsOneWidget,
      );
      expect(onMember(find.byType(BalanceRow)), findsNothing);
    });

    testWidgets('costs with others only: still All square with them', (
      tester,
    ) async {
      final auth = FakeAuth.signedInAs(sam);
      final money = moneyForSam(auth);
      seedJordanOwesYou(money);
      await pumpSam(tester, auth, money);
      await openMember(tester, alex.id);

      expect(onMember(find.byType(MemberSquareRow)), findsOneWidget);
    });
  });

  group('offline', () {
    testWidgets('Open, Copy, Pay and Nudge are off, a line says they need a '
        'connection, and they come back with it', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final money = moneyForSam(auth)..putPayLinks(jordan.id, jordanLinks);
      seedYouOweJordan(money);
      seedJordanOwesYou(money);
      final online = FakeOnlineStatus(online: false);
      await pumpSam(tester, auth, money, online: online);
      await openMember(tester, jordan.id);

      final buttons = [
        buttonOnMember(strings.settlePayOpen),
        buttonOnMember(strings.settlePayOpen, 1),
        buttonOnMember(strings.settlePayCopy),
        inside(
          memberRow('You owe Jordan'),
          find.widgetWithText(AppButton, strings.moneyTabPay),
        ).first,
      ];
      final nudge = inside(
        memberRow('Jordan owes you'),
        find.byType(NudgeButton),
      );
      for (final button in buttons) {
        expect(enabled(tester, button), isFalse);
      }
      expect(tester.widget<NudgeButton>(nudge).onPressed, isNull);
      // The same one-line banner Settle up has, saying why.
      expect(onMember(find.byType(OfflineBanner)), findsOneWidget);
      expect(
        onMember(find.text(strings.memberMoneyOfflineDetail)),
        findsOneWidget,
      );

      online.online = true;
      await tester.pumpAndSettle();
      for (final button in buttons) {
        expect(enabled(tester, button), isTrue);
      }
      expect(tester.widget<NudgeButton>(nudge).onPressed, isNotNull);
      expect(onMember(find.byType(OfflineBanner)), findsNothing);
    });
  });

  group('loading, failing and live', () {
    testWidgets('while the money loads the skeleton holds its place, then '
        'the profile shows', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final money = moneyForSam(auth)..readHold = Completer<void>();
      seedYouOweJordan(money);
      await pumpSam(tester, auth, money);
      await openMember(tester, jordan.id, settle: false);
      await tester.pump(LoadingTiming.quietFor);
      await tester.pump();

      expect(onMember(find.byType(MemberSkeleton)), findsOneWidget);
      expect(
        tester
            .widget<MemberSkeleton>(onMember(find.byType(MemberSkeleton)))
            .money,
        isTrue,
      );

      money.readHold!.complete();
      await tester.pumpAndSettle();
      expect(onMember(find.byType(MemberSkeleton)), findsNothing);
      expect(memberRowTitles(tester), ['You owe Jordan']);
    });

    testWidgets('money that can\'t be read shows the error state, and Try '
        'again reads it', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final money = moneyForSam(auth)..failure = MoneyFailureKind.offline;
      seedYouOweJordan(money);
      await pumpSam(tester, auth, money);
      await openMember(tester, jordan.id);

      expect(
        onMember(find.text(strings.memberLoadFailedTitle)),
        findsOneWidget,
      );

      money.failure = null;
      await tester.tap(
        buttonIn(onMember(find.byType(ErrorState)), strings.errorStateTryAgain),
      );
      await tester.pumpAndSettle();
      expect(memberRowTitles(tester), ['You owe Jordan']);
    });

    testWidgets('live: a new cost lands and a paid one leaves, ending on All '
        'square, without a pull down', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final money = moneyForSam(auth);
      await pumpSam(tester, auth, money);
      await openMember(tester, jordan.id);
      expect(onMember(find.byType(MemberSquareRow)), findsOneWidget);

      seedYouOweJordan(money);
      money.emitChange();
      await tester.pumpAndSettle();
      expect(memberRowTitles(tester), ['You owe Jordan']);
      expect(onMember(find.byType(MemberSquareRow)), findsNothing);

      await money.markPaid(
        jordan.id,
        BalanceSide.youOwe,
        MoneyScope.group(seedGroup),
      );
      money.emitChange();
      await tester.pumpAndSettle();
      expect(onMember(find.byType(BalanceRow)), findsNothing);
      expect(onMember(find.byType(MemberSquareRow)), findsOneWidget);
    });

    testWidgets('with Reduce Motion on, a row that lands crossfades in at '
        'its full height', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final auth = FakeAuth.signedInAs(sam);
      final money = moneyForSam(auth);
      seedYouOweJordan(money);
      await pumpSam(tester, auth, money);
      await openMember(tester, jordan.id);

      seedJordanOwesYou(money);
      money.emitChange();
      final row = memberRow('Jordan owes you');
      for (var i = 0; i < 60 && row.evaluate().isEmpty; i++) {
        await tester.pump(AppDurations.durationStagger ~/ 4);
      }
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(row, findsOneWidget);
      final room = tester
          .widgetList<Align>(
            find.ancestor(of: row, matching: find.byType(Align)),
          )
          .where((a) => a.heightFactor != null)
          .first;
      expect(room.heightFactor, 1);
      final fade = tester
          .widgetList<Opacity>(
            find.ancestor(of: row, matching: find.byType(Opacity)),
          )
          .first;
      expect(fade.opacity, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
