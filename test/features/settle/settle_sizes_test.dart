// Settle up, its Zelle toast and Paid state, and Owed to you nudged, hold
// on the smallest, an everyday and the largest phone, at the default, twice
// and the largest text: every word readable and none broken, every button
// whole, nothing cut short.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/features/money/pay_links.dart';
import 'package:rounds/features/settle/settle_skeleton.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_online_status.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'settle_test_kit.dart';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('MvpSettle and MvpSettleZelle: nothing is clipped $where', (
        tester,
      ) async {
        PhoneChannel(tester);
        await openSettle(tester, phone: phone, textScale: scale);
        expect(tester.takeException(), isNull);

        await expectReachable(tester, onBalance(find.byType(TopBarBack)));
        await expectReachable(tester, onBalance(find.text('You owe Jordan')));
        await expectReachable(
          tester,
          onBalance(find.text(r'Cabin weekend · $108 split 6 ways')),
        );
        await expectReachable(
          tester,
          onBalance(find.text('jordan@example.com')),
        );
        await expectReachable(
          tester,
          button(strings.settlePayCopy),
          whole: true,
        );
        await expectReachable(
          tester,
          button(strings.settleMarkPaid),
          whole: true,
        );
        await expectReachable(
          tester,
          onBalance(find.textContaining('never touches the money')),
        );
        expectNoBrokenWords(tester);

        await tapButton(tester, strings.settlePayCopy);
        await seeToast(tester, r'Copied. Send Jordan $18 from your bank app.');
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
        await tester.pumpAndSettle();
      });

      testWidgets('MvpSettlePaid: nothing is clipped $where', (tester) async {
        PhoneChannel(tester);
        await openSettle(tester, phone: phone, textScale: scale);
        await tapButton(tester, strings.settleMarkPaid);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await expectReachable(
          tester,
          onBalance(find.text('You and Jordan are all square')),
        );
        await expectReachable(
          tester,
          onBalance(find.textContaining('marked paid just now')),
        );
        await expectReachable(tester, button(strings.settleDone), whole: true);
        await expectReachable(tester, button(strings.settleUndo), whole: true);
        expectNoBrokenWords(tester);
      });

      testWidgets('MvpOwedNudged, offline: nothing is clipped $where', (
        tester,
      ) async {
        final auth = FakeAuth.signedInAs(sam);
        final money = boardsMoney(auth)..nudgedAt[alex.id] = testToday.toUtc();
        await openSettle(
          tester,
          money: money,
          owed: true,
          online: FakeOnlineStatus(online: false),
          phone: phone,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);

        await expectReachable(
          tester,
          onBalance(find.text(strings.offlineBannerTitle)),
          tappable: false,
        );
        await expectReachable(tester, onBalance(find.text('Alex owes you')));
        await expectReachable(
          tester,
          button(strings.owedNudgedToday),
          whole: true,
        );
        await expectReachable(
          tester,
          button(strings.settleMarkPaid),
          whole: true,
        );
        await expectReachable(
          tester,
          onBalance(find.textContaining('You can nudge again tomorrow.')),
        );
        expectNoBrokenWords(tester);
      });

      testWidgets('MvpMemberNoPay line holds $where', (tester) async {
        final auth = FakeAuth.signedInAs(sam);
        final money = boardsMoney(auth)
          ..putPayLinks(jordan.id, const PayLinks.none());
        await openSettle(tester, money: money, phone: phone, textScale: scale);
        await expectReachable(
          tester,
          onBalance(find.text(strings.settleNoPayLinks)),
        );
        await expectReachable(
          tester,
          onBalance(find.text('Jordan can add them in their profile.')),
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('the skeleton holds $where', (tester) async {
        final auth = FakeAuth.signedInAs(sam);
        final money = boardsMoney(auth)..hold = Completer<void>();
        await openSettle(
          tester,
          money: money,
          phone: phone,
          textScale: scale,
          settle: false,
        );
        await tester.pump(LoadingTiming.quietFor);
        await tester.pump();
        expect(onBalance(find.byType(SettleSkeleton)), findsOneWidget);
        expect(tester.takeException(), isNull);
        money.hold!.complete();
        money.hold = null;
        await tester.pumpAndSettle();
        expectNoBrokenWords(tester);
      });
    }
  }
}
