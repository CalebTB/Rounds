// Rounds+ on top of Group settings (V2PlusManageFree, On, Member, Lapsed):
// one plain word for a free group, who it is on while a group has it, and
// the yellow line once it has ended, as the buyer and as anyone else, on a
// phone that can buy and one that can't, in the group it is on for and in
// no other.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/manage/manage_header.dart';
import 'package:rounds/features/plus/buy/buy_screen.dart';
import 'package:rounds/features/plus/manage/manage_plus_row.dart';
import 'package:rounds/features/plus/manage/test_pass_control.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/plus/pass/pass_failure.dart';
import 'package:rounds/features/plus/pass_page/pass_screen.dart';

import '../../../support/app_harness.dart';
import 'plus_row_kit.dart';

void main() {
  for (final (who, me) in [('the owner', sam), ('a member', alex)]) {
    testWidgets('a free group: the one word, to $who, opening the Buy '
        'screen', (tester) async {
      final phone = PlusPhone(me: me);
      await phone.openManage(tester);

      expect(wordsIn(tester, find.byType(ManagePlusRow)), ['Rounds+']);
      expect(onPlus(find.byType(AppChip)), findsNothing);
      await tapAndSettle(tester, plusRow());
      expect(
        tester.widget<BuyScreen>(find.byType(BuyScreen)).groupId,
        phone.group,
      );
    });
  }

  testWidgets('it is under the group’s name and over the first list', (
    tester,
  ) async {
    await PlusPhone().openManage(tester);
    final row = tester.getRect(plusRow());
    expect(
      row.top,
      greaterThan(tester.getRect(find.byType(ManageHeader)).bottom),
    );
    expect(
      row.bottom,
      lessThan(tester.getRect(find.text(strings.manageGroupName)).top),
    );
  });

  group('while the group has it', () {
    for (final (what, me, pass, line) in [
      ('its buyer', sam, passOf(sam, me: sam), 'On you · renews Jan 9, 2028'),
      (
        'its buyer, renewal off',
        sam,
        passOf(sam, me: sam, renews: false),
        'On you · ends Jan 9, 2028',
      ),
      (
        'its buyer, whose payment failed',
        sam,
        passOf(sam, me: sam, state: PassState.grace),
        'On you · stays on until Jan 9, 2028',
      ),
      ('a member', alex, passOf(sam, me: alex), 'On Sam · renews Jan 9, 2028'),
      (
        'a member, renewal off',
        alex,
        passOf(sam, me: alex, renews: false),
        'On Sam · ends Jan 9, 2028',
      ),
      (
        'a member, and nothing of the failed payment',
        alex,
        passOf(sam, me: alex, state: PassState.grace),
        'On Sam',
      ),
      (
        'a member, the buyer’s account gone',
        alex,
        passOf(sam, me: alex, renews: false, gone: true),
        'Ends Jan 9, 2028',
      ),
    ]) {
      testWidgets('On, and "$line", to $what', (tester) async {
        final phone = PlusPhone(me: me)..has(pass);
        await phone.openManage(tester);
        expect(wordsIn(tester, find.byType(ManagePlusRow)), [
          'Rounds+',
          'On',
          line,
        ]);
        await tapAndSettle(tester, plusRow());
        expect(find.byType(PassScreen), findsOneWidget);
        expect(find.byType(BuyScreen), findsNothing);
      });
    }

    testWidgets('an Android phone reads the same, and opens the same', (
      tester,
    ) async {
      final phone = PlusPhone(me: sam, canBuy: false)
        ..has(passOf(sam, me: sam));
      await phone.openManage(tester);
      expect(wordsIn(tester, find.byType(ManagePlusRow)), [
        'Rounds+',
        'On',
        'On you · renews Jan 9, 2028',
      ]);
      await tapAndSettle(tester, plusRow());
      expect(find.byType(PassScreen), findsOneWidget);
    });

    testWidgets('with the pass itself unread, On stands alone', (tester) async {
      final phone = PlusPhone()..has(passOf(sam, me: sam));
      phone.passes.failure = const PassFailure(PassFailureKind.offline);
      await phone.openManage(tester);
      expect(wordsIn(tester, find.byType(ManagePlusRow)), ['Rounds+', 'On']);
    });
  });

  group('once it has ended', () {
    final ended = DateTime.utc(testToday.year, 11, 15, 18);

    for (final (who, me, canBuy) in [
      ('its buyer', sam, true),
      ('a member', alex, true),
      ('an Android phone', sam, false),
    ]) {
      testWidgets('the yellow line, to $who, and Renew opens the Buy '
          'screen', (tester) async {
        final phone = PlusPhone(me: me, canBuy: canBuy)
          ..has(
            passOf(
              sam,
              me: me,
              state: PassState.lapsed,
              renews: false,
              until: ended,
            ),
          );
        await phone.openManage(tester);
        expect(plusRow(), findsNothing);
        expect(find.text('Rounds+ ended on Nov 15'), findsOneWidget);
        expect(find.text('Nothing was deleted.'), findsOneWidget);

        await tapAndSettle(
          tester,
          onPlus(find.widgetWithText(AppButton, strings.plusPassRenew)).first,
        );
        expect(
          tester.widget<BuyScreen>(find.byType(BuyScreen)).groupId,
          phone.group,
        );
      });
    }

    testWidgets('another year’s day has its year', (tester) async {
      final phone = PlusPhone()
        ..has(
          passOf(
            sam,
            me: sam,
            state: PassState.lapsed,
            until: DateTime.utc(testToday.year - 1, 11, 15, 18),
          ),
        );
      await phone.openManage(tester);
      expect(
        find.text('Rounds+ ended on Nov 15, ${testToday.year - 1}'),
        findsOneWidget,
      );
    });
  });

  testWidgets('a person in two groups, one with Rounds+: On in that one, the '
      'plain word in the other', (tester) async {
    final phone = PlusPhone()..has(passOf(sam, me: sam));
    await phone.openManage(tester);
    expect(onPlus(find.byType(AppChip)), findsOneWidget);

    await goTo(tester, manageOf(phone.other));
    expect(find.text('Work Friends'), findsWidgets);
    expect(wordsIn(tester, find.byType(ManagePlusRow)), ['Rounds+']);
    await tapAndSettle(tester, plusRow());
    expect(
      tester.widget<BuyScreen>(find.byType(BuyScreen)).groupId,
      phone.other,
    );
  });

  testWidgets('pulling down reads the pass again', (tester) async {
    final phone = PlusPhone();
    await phone.openManage(tester);
    phone.passes.reads.clear();
    await tester.fling(find.byType(ManageHeader), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(phone.passes.reads, contains(phone.group));
  });

  testWidgets('Test pass isn’t there unless the build offers it', (
    tester,
  ) async {
    await PlusPhone().openManage(tester);
    expect(find.byType(TestPassControl), findsNothing);
  });
}
