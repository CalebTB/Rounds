// Money's rows in the bell's list (MvpInbox's Pay row; Sprint 10): a new
// cost you're in, a balance marked paid, and a balance nudge, worded with
// the person in bold and each amount as the money screens write it. A
// nudge, and a new cost, carry Pay while you still owe the person behind
// it, off while offline. A new cost opens its Expense screen, a nudge
// Settle up with whoever nudged, both inside Home, and a balance marked
// paid the Money tab. Only a balance marked paid leaves the bell still.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/expense/expense_screen.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_row.dart';
import 'package:rounds/features/inbox/inbox_row_reader.dart';
import 'package:rounds/features/inbox/inbox_screen.dart';
import 'package:rounds/features/inbox/inbox_words.dart';
import 'package:rounds/features/money/money_repository.dart';
import 'package:rounds/features/money_tab/money_screen.dart';
import 'package:rounds/features/settle/settle_screen.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import '../../support/router_path.dart';
import 'inbox_test_kit.dart';

/// Jordan's nudge about the $18 Alex owes them, on Monday.
InboxItem nudgeRow({String id = 'nudge', int cents = 1800}) => InboxItem(
  id: id,
  kind: PushKind.balanceNudge,
  actorId: jordan.id,
  actorName: jordan.firstName,
  title: '',
  amountCents: cents,
  createdAt: fivePmInCentral.subtract(const Duration(days: 5)),
);

/// Sam's $96 of groceries at Friendsgiving, Alex's share $16.
InboxItem costRow({
  String note = 'Groceries',
  String title = 'Friendsgiving',
}) => InboxItem(
  id: 'cost',
  kind: PushKind.expenseNew,
  eventId: 'friendsgiving',
  actorId: sam.id,
  actorName: sam.firstName,
  title: title,
  expenseId: 'groceries',
  amountCents: 9600,
  shareCents: 1600,
  note: note,
  createdAt: fivePmInCentral.subtract(const Duration(hours: 1)),
);

/// Riley marked paid the $12.50 they owed Alex, or [by] the other side.
InboxItem paidRow({InboxPaidBy by = InboxPaidBy.debtor}) => InboxItem(
  id: 'paid',
  kind: PushKind.balancePaid,
  actorId: riley.id,
  actorName: riley.firstName,
  title: '',
  amountCents: 1250,
  paidBy: by,
  createdAt: fivePmInCentral.subtract(const Duration(days: 1)),
);

/// Alex owes Jordan $18 for the cabin, and Sam $16 for the groceries.
void owes(InboxWorld world, {bool toJordan = true, bool toSam = true}) {
  if (toJordan) {
    world.money.split(
      id: 'cabin',
      eventId: 'cabin-weekend',
      eventTitle: 'Cabin weekend',
      payerId: jordan.id,
      amountCents: 3600,
      note: 'Cabin + groceries',
      people: [jordan.id, alex.id],
    );
  }
  if (toSam) {
    world.money.split(
      id: 'groceries',
      eventId: 'friendsgiving',
      eventTitle: 'Friendsgiving',
      payerId: sam.id,
      amountCents: 9600,
      note: 'Groceries',
      people: [for (final person in testPeople.take(6)) person.id],
    );
  }
}

String said(InboxItem item) =>
    strings.inboxSentenceText(item, zone, twentyFourHour: false);

InboxRow rowSaying(WidgetTester tester, String words) => tester
    .widgetList<InboxRow>(onInbox(find.byType(InboxRow)))
    .singleWhere(
      (row) =>
          '${row.sentence.before}${row.sentence.name ?? ''}${row.sentence.after}'
              .contains(words),
    );

Finder buttonIn(WidgetTester tester, String words) => find.descendant(
  of: find.byWidget(rowSaying(tester, words)),
  matching: find.byType(AppButton),
);

/// How far the bell's icon is turned, in degrees.
double bellTurn(WidgetTester tester) {
  final m = tester
      .widget<Transform>(
        find
            .ancestor(
              of: find.descendant(of: bell, matching: find.byType(AppIcon)),
              matching: find.byType(Transform),
            )
            .first,
      )
      .transform;
  return math.atan2(m.entry(1, 0), m.entry(0, 0)) * 180 / math.pi;
}

void main() {
  group('reading the rows', () {
    Map<String, dynamic> serverRow(
      String kind,
      Map<String, dynamic> data, {
      String? eventId,
    }) => {
      'id': 'n1',
      'kind': kind,
      'event_id': eventId,
      'actor_id': jordan.id,
      'data': data,
      'created_at': '2026-11-28T15:00:00Z',
    };

    test('a new cost, with its event, the cost and the amounts in cents', () {
      final item = InboxRowReader.read(
        serverRow('expense_new', {
          'title': 'Friendsgiving',
          'starts_at': '2026-11-28T23:00:00Z',
          'time_zone': 'America/Chicago',
          'actor_name': 'Jordan',
          'expense_id': 'groceries',
          'amount_cents': 9600,
          'share_cents': 1600,
          'note': 'Groceries',
        }, eventId: 'friendsgiving'),
      )!;
      expect(item.kind, PushKind.expenseNew);
      expect(item.eventId, 'friendsgiving');
      expect(item.expenseId, 'groceries');
      expect(item.amountCents, 9600);
      expect(item.shareCents, 1600);
      expect(item.note, 'Groceries');
      expect(item.asks, InboxAsk.pay);
      expect(
        item.target,
        const PushTarget(
          kind: PushKind.expenseNew,
          eventId: 'friendsgiving',
          expenseId: 'groceries',
        ),
      );
    });

    test('a balance marked paid and a nudge, with no event', () {
      final paid = InboxRowReader.read(
        serverRow('balance_paid', {
          'actor_name': 'Jordan',
          'side': 'creditor',
          'amount_cents': 1250,
          'share_count': 2,
          'paid_at': '2026-11-28T15:00:00.123456Z',
        }),
      )!;
      expect(paid.kind, PushKind.balancePaid);
      expect(paid.eventId, isNull);
      expect(paid.paidBy, InboxPaidBy.creditor);
      expect(paid.amountCents, 1250);
      expect(paid.asks, isNull);
      expect(paid.target, const PushTarget(kind: PushKind.balancePaid));

      final nudge = InboxRowReader.read(
        serverRow('balance_nudge', {
          'actor_name': 'Jordan',
          'amount_cents': 1800,
        }),
      )!;
      expect(nudge.kind, PushKind.balanceNudge);
      expect(nudge.amountCents, 1800);
      expect(nudge.asks, InboxAsk.pay);
      expect(
        nudge.target,
        PushTarget(kind: PushKind.balanceNudge, personId: jordan.id),
      );
    });

    test('a money row missing what its sentence says is left out', () {
      for (final row in [
        serverRow('expense_new', {
          'title': 'Friendsgiving',
          'amount_cents': 9600,
          'note': 'Groceries',
          'expense_id': 'groceries',
        }, eventId: 'friendsgiving'),
        serverRow('expense_new', {
          'title': 'Friendsgiving',
          'amount_cents': 9600,
          'share_cents': 1600,
          'note': 'Groceries',
        }, eventId: 'friendsgiving'),
        serverRow('expense_new', {
          'amount_cents': 9600,
          'share_cents': 1600,
          'note': 'Groceries',
          'expense_id': 'groceries',
        }),
        serverRow('balance_paid', {'amount_cents': 1250}),
        serverRow('balance_paid', {'side': 'debtor'}),
        serverRow('balance_nudge', {'amount_cents': '1800'}),
        serverRow('balance_nudge', {'amount_cents': -1}),
      ]) {
        expect(InboxRowReader.read(row), isNull, reason: '$row');
      }
    });
  });

  group('the words', () {
    test('a nudge as MvpInbox words it, but for the event it can\'t name', () {
      expect(said(nudgeRow()), 'Jordan nudged you about \$18.');
      expect(said(nudgeRow(cents: 1850)), 'Jordan nudged you about \$18.50.');
    });

    test('a new cost names the payer, the cost, what for, the event and your '
        'share', () {
      expect(
        said(costRow()),
        'Sam added \$96 for Groceries at Friendsgiving. Your share is \$16.',
      );
    });

    test('a balance marked paid reads from your side', () {
      expect(
        said(paidRow()),
        'Riley marked the \$12.50 they owed you as paid.',
      );
      expect(
        said(paidRow(by: InboxPaidBy.creditor)),
        'Riley marked the \$12.50 you owed them as paid.',
      );
    });

    test('the person is the bold part', () {
      for (final item in [nudgeRow(), costRow(), paidRow()]) {
        final words = strings.inboxSentence(item, zone, twentyFourHour: false);
        expect(words.name, item.actorName);
      }
    });
  });

  group('the list', () {
    testWidgets('a nudge you still owe on carries Pay, coral as the first '
        'button; a new cost carries Pay too; a mark only tells', (
      tester,
    ) async {
      final world = InboxWorld(items: [costRow(), paidRow(), nudgeRow()]);
      owes(world);
      await world.pump(tester);
      await openInbox(tester);

      final costPay = tester.widget<AppButton>(buttonIn(tester, 'Groceries'));
      expect(costPay.label, strings.inboxPay);
      expect(costPay.tone, AppButtonTone.accent);
      final nudgePay = tester.widget<AppButton>(buttonIn(tester, 'nudged'));
      expect(nudgePay.label, strings.inboxPay);
      expect(nudgePay.tone, AppButtonTone.secondary);
      expect(buttonIn(tester, 'marked'), findsNothing);
      expect(onInbox(find.text(strings.inboxPay)), findsNWidgets(2));
    });

    testWidgets('once nothing is owed to them, the row has no Pay', (
      tester,
    ) async {
      final world = InboxWorld(items: [costRow(), nudgeRow()]);
      owes(world, toJordan: false);
      await world.pump(tester);
      await openInbox(tester);

      expect(buttonIn(tester, 'nudged'), findsNothing);
      expect(buttonIn(tester, 'Groceries'), findsOneWidget);
    });

    testWidgets('when balances can\'t be read, no row carries Pay, and the '
        'list still shows', (tester) async {
      final world = InboxWorld(items: [nudgeRow()]);
      owes(world);
      world.money.failure = MoneyFailureKind.refused;
      await world.pump(tester);
      await openInbox(tester);

      expect(onInbox(find.byType(InboxRow)), findsOneWidget);
      expect(onInbox(find.byType(AppButton)), findsNothing);
    });

    testWidgets('Pay on a nudge opens Settle up with Jordan inside Home', (
      tester,
    ) async {
      final world = InboxWorld(items: [nudgeRow()]);
      owes(world);
      await world.pump(tester);
      await openInbox(tester);

      await tester.tap(buttonIn(tester, 'nudged'));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.settleOn(AppRoutes.home, jordan.id));
      expect(
        tester.widget<SettleScreen>(find.byType(SettleScreen)).personId,
        jordan.id,
      );
    });

    testWidgets('a new cost\'s row opens its Expense screen inside Home', (
      tester,
    ) async {
      final world = InboxWorld(items: [costRow()]);
      await world.pump(tester);
      await openInbox(tester);

      await tester.tap(onInbox(find.byType(InboxRow)));
      await tester.pumpAndSettle();
      expect(
        routerPath(tester),
        AppRoutes.expenseOn(AppRoutes.home, 'groceries'),
      );
      expect(
        tester.widget<ExpenseScreen>(find.byType(ExpenseScreen)).expenseId,
        'groceries',
      );
    });

    testWidgets('a balance marked paid opens the Money tab', (tester) async {
      final world = InboxWorld(items: [paidRow()]);
      await world.pump(tester);
      await openInbox(tester);

      await tester.tap(onInbox(find.byType(InboxRow)));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.money);
      expect(find.byType(MoneyScreen), findsOneWidget);
    });

    testWidgets('offline, Pay is off, and the row still opens Settle up', (
      tester,
    ) async {
      final world = InboxWorld(items: [nudgeRow()]);
      owes(world);
      world.online.online = false;
      await world.pump(tester);
      await openInbox(tester);

      final pay = tester.widget<AppButton>(buttonIn(tester, 'nudged'));
      expect(pay.label, strings.inboxPay);
      expect(pay.onPressed, isNull);

      world.online.online = true;
      await tester.pumpAndSettle();
      expect(
        tester.widget<AppButton>(buttonIn(tester, 'nudged')).onPressed,
        isNotNull,
      );
      world.online.online = false;
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: onInbox(find.byType(InboxRow)),
          matching: find.byType(AppAvatar),
        ),
      );
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.settleOn(AppRoutes.home, jordan.id));
    });

    testWidgets('with nothing yet, the board\'s words: paybacks', (
      tester,
    ) async {
      final world = InboxWorld();
      await world.pump(tester);
      await openInbox(tester);

      expect(
        onInbox(
          find.text(
            'Invites, plan changes and paybacks show up here, even if you '
            'turn pushes off.',
          ),
        ),
        findsOneWidget,
      );
    });
  });

  group('the bell', () {
    Future<void> arrive(
      WidgetTester tester,
      InboxWorld world,
      InboxItem row,
    ) async {
      world.inbox.items.add(row);
      world.pushes.arrive(row.target, notificationId: row.id);
      await tester.pump();
      await tester.pump();
    }

    testWidgets('a balance marked paid gives the dot only', (tester) async {
      final world = InboxWorld();
      await world.pump(tester);

      await arrive(tester, world, paidRow());
      expect(bellButton(tester).showDot, isTrue);
      for (var i = 0; i < 6; i++) {
        await tester.pump(AppDurations.durationSlow ~/ 6);
        expect(bellTurn(tester), 0, reason: 'no swing');
      }
      await tester.pumpAndSettle();
    });

    testWidgets('a nudge and a new cost ring it', (tester) async {
      final world = InboxWorld();
      await world.pump(tester);

      for (final row in [nudgeRow(), costRow()]) {
        await arrive(tester, world, row);
        await tester.pump(AppDurations.durationSlow * 0.1);
        expect(bellTurn(tester), isNot(0), reason: '${row.kind}');
        await tester.pumpAndSettle();
      }
    });

    testWidgets('with Reduce Motion on, a nudge leaves the bell still', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final world = InboxWorld();
      await world.pump(tester);

      await arrive(tester, world, nudgeRow());
      for (var i = 0; i < 4; i++) {
        await tester.pump(AppDurations.durationFast ~/ 4);
        expect(bellTurn(tester), 0);
      }
      expect(bellButton(tester).showDot, isTrue);
      await tester.pumpAndSettle();
    });
  });

  group('sizes', () {
    setUpAll(loadRoboto);

    for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
      for (final scale in phoneTextScales) {
        testWidgets('the money rows with long words: nothing is clipped and '
            'each Pay can be tapped on the ${phone.name} at ${scale}x text', (
          tester,
        ) async {
          final world = InboxWorld(
            items: [
              costRow(
                note: 'Firewood, marshmallows and the long drive up',
                title: 'Friendsgiving potluck, games and a long walk',
              ),
              paidRow(),
              nudgeRow(cents: 123456),
            ],
          );
          owes(world);
          await world.pump(tester, phone: phone, textScale: scale);
          await openInbox(tester);

          for (final row in tester.widgetList<InboxRow>(
            onInbox(find.byType(InboxRow)),
          )) {
            await expectReachable(
              tester,
              onInbox(find.byWidget(row)),
              tappable: false,
            );
          }
          final pays = onInbox(
            find.widgetWithText(AppButton, strings.inboxPay),
          );
          expect(pays, findsNWidgets(2));
          for (var i = 0; i < 2; i++) {
            await expectReachable(tester, pays.at(i), whole: true);
          }
          expectNoBrokenWords(tester, within: find.byType(InboxScreen));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
