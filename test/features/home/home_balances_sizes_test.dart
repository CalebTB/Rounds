// Home's Balances (MvpHome, MvpHomeOffline; Sprint 10) holds on the
// smallest (320) and the largest (430) phone, at 1x, 2x and 3.1x text:
// every row, amount, Pay and Nudge readable, whole and reachable, no word
// broken; and with long names, events and amounts nothing overflows.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/home/home_balances.dart';

import '../../support/app_harness.dart';
import '../../support/fake_online_status.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'home_balances_kit.dart';
import 'home_support.dart';

/// A first name as long as the server takes: 40 characters.
const longName = 'Maximiliana Josephine Alexandrina Rosey';

void main() {
  setUpAll(loadRoboto);

  test('the long name is as long as the server takes', () {
    expect('${longName}s'.runes.length, 40);
  });

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      for (final offline in [false, true]) {
        final board = offline ? 'MvpHomeOffline' : 'MvpHome';
        testWidgets('$board Balances: nothing is clipped $where', (
          tester,
        ) async {
          final world = balancesWorld();
          final money = moneyOf(world);
          seedMvpHome(money, world);
          await pumpHome(
            tester,
            world,
            money,
            online: FakeOnlineStatus(online: !offline),
            phone: phone,
            textScale: scale,
          );
          expect(tester.takeException(), isNull);

          // Scrolled to, as a friend would: at the largest text the list
          // doesn't build what is far below the screen until it nears.
          await tester.scrollUntilVisible(
            onHome(strings.homeBalancesHeading),
            AppSizes.rowMin,
            scrollable: find
                .descendant(
                  of: find.byType(LoadView),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await expectReachable(
            tester,
            onHome(strings.homeBalancesHeading),
            tappable: false,
          );
          await expectReachable(tester, onHome(strings.homeBalancesSettleUp));
          for (final title in ['You owe Jordan', 'Alex owes you']) {
            await expectReachable(
              tester,
              homeRow(title),
              whole: true,
              tappable: false,
            );
          }
          for (final text in ['Cabin weekend', 'Pizza night', r'$18', r'$12']) {
            await expectReachable(
              tester,
              find.descendant(of: balances, matching: find.text(text)),
              tappable: false,
            );
          }
          await expectReachable(
            tester,
            inRow(
              homeRow('You owe Jordan'),
              find.widgetWithText(AppButton, strings.moneyTabPay),
            ).first,
            whole: true,
            tappable: !offline,
          );
          await expectReachable(
            tester,
            inRow(homeRow('Alex owes you'), find.byType(NudgeButton)),
            whole: true,
            tappable: !offline,
          );
          expectNoBrokenWords(tester, within: balances);
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('long names, events and amounts: nothing overflows $where', (
        tester,
      ) async {
        final world = balancesWorld();
        final money = moneyOf(world);
        seedMvpHome(money, world);
        money.names['long'] = '${longName}s';
        for (final (i, payer) in ['long', sam.id].indexed) {
          money.split(
            id: 'long-$i',
            eventId: 'long',
            eventTitle: 'The very long annual end of summer cabin weekend',
            payerId: payer,
            amountCents: 1234600,
            note: 'Everything',
            people: ['long', sam.id],
            createdAt: world.clock.now().toUtc(),
          );
        }
        await pumpHome(tester, world, money, phone: phone, textScale: scale);
        expect(tester.takeException(), isNull);

        final rows = find.descendant(
          of: balances,
          matching: find.byType(BalanceRow),
        );
        // Jordan and the long name you owe, then the long name owing you.
        final titles = rowTitles(tester);
        expect(
          titles.take(2),
          unorderedEquals(['You owe Jordan', 'You owe ${longName}s']),
        );
        expect(titles.last, '${longName}s owes you');
        // Each row shows, and its button, the row's only target, can be
        // tapped.
        for (var i = 0; i < homeBalancesShown; i++) {
          final row = rows.at(i);
          final button = find.descendant(
            of: row,
            matching: find.byWidgetPredicate(
              (w) => w is AppButton || w is NudgeButton,
            ),
          );
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
          await tester.ensureVisible(button);
          await tester.pumpAndSettle();
          expect(button.hitTestable(), findsOneWidget);
        }
        expect(
          find.descendant(of: balances, matching: find.text(r'$6,173')),
          findsNWidgets(2),
        );
        expectNoBrokenWords(tester, within: balances);
        expect(tester.takeException(), isNull);
      });
    }
  }

  // The boards draw the amount and Pay or Nudge beside the words, at the
  // row's end. A Nudge holding room for "Nudged" once pushed them under
  // the name at the normal text size on an everyday phone (Dec 2).
  testWidgets('at the normal text, the amount and its button sit beside '
      'the words on an everyday phone', (tester) async {
    final world = balancesWorld();
    final money = moneyOf(world);
    seedMvpHome(money, world);
    await pumpHome(tester, world, money, phone: everydayPhone);
    expect(tester.takeException(), isNull);

    for (final (title, event, amount) in [
      ('You owe Jordan', 'Cabin weekend', r'$18'),
      ('Alex owes you', 'Pizza night', r'$12'),
    ]) {
      final row = homeRow(title);
      final button = inRow(
        row,
        find.byWidgetPredicate((w) => w is AppButton || w is NudgeButton),
      ).first;
      final words = tester
          .getRect(find.descendant(of: row, matching: find.text(title)))
          .expandToInclude(
            tester.getRect(
              find.descendant(of: row, matching: find.text(event)),
            ),
          );
      for (final part in [
        find.descendant(of: row, matching: find.text(amount)),
        button,
      ]) {
        final rect = tester.getRect(part);
        expect(rect.left, greaterThan(words.right), reason: '$title: $part');
        expect(rect.center.dy, inInclusiveRange(words.top, words.bottom));
      }
    }
  });
}
