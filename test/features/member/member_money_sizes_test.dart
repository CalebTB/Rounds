// A member's pay links and "Between you two" (MvpMember, MvpMemberNoPay;
// Sprint 10) hold on the smallest (320) and the largest (430) phone, at
// 1x, 2x and 3.1x text, online and off: every line readable, every button
// whole and reachable, no word broken; with the longest handles too.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/member/member_square_row.dart';
import 'package:rounds/features/money/pay_links.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_online_status.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'member_money_kit.dart';
import 'member_test_kit.dart';

/// Pay links as long as the server takes: 100 characters each.
final longLinks = PayLinks(
  venmo: 'v' * 100,
  cashApp: 'c' * 100,
  zelle: '${'z' * 88}@example.com',
);

void main() {
  setUpAll(loadRoboto);

  test('the long links are as long as the server takes', () {
    expect(longLinks.venmo!.length, 100);
    expect(longLinks.zelle!.length, 100);
  });

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      for (final offline in [false, true]) {
        final state = offline ? ', offline' : '';
        testWidgets('MvpMember$state: nothing is clipped $where', (
          tester,
        ) async {
          final auth = FakeAuth.signedInAs(sam);
          final money = moneyForSam(auth)..putPayLinks(jordan.id, jordanLinks);
          seedYouOweJordan(money);
          seedJordanOwesYou(money);
          await pumpSam(
            tester,
            auth,
            money,
            online: FakeOnlineStatus(online: !offline),
            phone: phone,
            textScale: scale,
          );
          await openMember(tester, jordan.id);
          expect(tester.takeException(), isNull);

          for (final text in [
            'PAY JORDAN',
            '@jordan-k',
            r'$jordank',
            'jordan@example.com',
            'BETWEEN YOU TWO',
            'Cabin weekend',
            'Friendsgiving',
            r'$18',
            r'$15',
          ]) {
            await expectReachable(
              tester,
              onMember(find.text(text)),
              tappable: false,
            );
          }
          for (final title in ['You owe Jordan', 'Jordan owes you']) {
            await expectReachable(
              tester,
              memberRow(title),
              whole: true,
              tappable: false,
            );
          }
          for (final button in [
            onMember(
              find.widgetWithText(AppButton, strings.settlePayOpen),
            ).first,
            onMember(find.widgetWithText(AppButton, strings.settlePayCopy)),
            inside(
              memberRow('You owe Jordan'),
              find.widgetWithText(AppButton, strings.moneyTabPay),
            ).first,
            inside(memberRow('Jordan owes you'), find.byType(NudgeButton)),
          ]) {
            await expectReachable(
              tester,
              button,
              whole: true,
              tappable: !offline,
            );
          }
          expectNoBrokenWords(tester);
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('MvpMemberNoPay: nothing is clipped $where', (tester) async {
        final auth = FakeAuth.signedInAs(sam);
        await pumpSam(
          tester,
          auth,
          moneyForSam(auth),
          phone: phone,
          textScale: scale,
        );
        await openMember(tester, alex.id);
        expect(tester.takeException(), isNull);

        for (final text in [
          'PAY ALEX',
          strings.settleNoPayLinks,
          strings.settleNoPayLinksDetail('Alex'),
          'BETWEEN YOU TWO',
          strings.memberMoneySquareTitle,
          strings.memberMoneySquareMessage,
        ]) {
          await expectReachable(
            tester,
            onMember(find.text(text)),
            tappable: false,
          );
        }
        await expectReachable(
          tester,
          onMember(find.byType(MemberSquareRow)),
          whole: true,
          tappable: false,
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('the longest pay links: nothing overflows $where', (
        tester,
      ) async {
        final auth = FakeAuth.signedInAs(sam);
        final money = moneyForSam(auth)..putPayLinks(jordan.id, longLinks);
        await pumpSam(tester, auth, money, phone: phone, textScale: scale);
        await openMember(tester, jordan.id);
        expect(tester.takeException(), isNull);

        for (final handle in [
          '@${longLinks.venmo}',
          '\$${longLinks.cashApp}',
          longLinks.zelle!,
        ]) {
          await expectReachable(
            tester,
            onMember(find.text(handle)),
            tappable: false,
          );
        }
        await expectReachable(
          tester,
          onMember(find.widgetWithText(AppButton, strings.settlePayCopy)),
          whole: true,
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
