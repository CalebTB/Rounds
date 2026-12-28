// A Rounds+ pass's cost from the server (plus-3 Part M), against a stand-in
// for Supabase's REST API: a group asks for its own costs beside its
// events', a one-off never does; a pass's rows are on no event; and what
// Apple charged for is asked for only when a read holds one.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/money/balance_side.dart';
import 'package:rounds/features/money/cost_kind.dart';
import 'package:rounds/features/money/money_failure.dart';
import 'package:rounds/features/money/money_scope.dart';
import 'package:rounds/features/money/pass_charge.dart';
import 'package:rounds/features/money/supabase_money_repository.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';

import '../../support/fake_postgrest.dart';

const usuals = '5c1d3b9f-7e2a-4f9b-8d0c-3e8f6a0b2c5d';
const oneOff = '8a2e4c6f-1b3d-4e5f-9a7b-0c2d4e6f8a1b';
const sam = '00000000-0000-4000-8000-000000000001';
const alex = '00000000-0000-4000-8000-000000000003';

/// A row of `balance_items`: Sam's pass, or a cost on an event.
Map<String, Object?> itemRow(String id, {bool pass = true}) => {
  'expense_id': id,
  'kind': pass ? 'pass' : 'event',
  'event_id': pass ? null : 'cabin-weekend',
  'event_title': pass ? null : 'Cabin weekend',
  'note': pass ? 'Rounds pass' : 'Groceries',
  'expense_cents': 2499,
  'people_count': 7,
  'share_cents': 357,
  'direction': BalanceSide.youOwe.wire,
  'created_at': '2027-01-11T18:00:00Z',
};

/// `pass_split_charges`' answer: the pass's cost, and an older one.
final chargeRows = [
  {
    'expense_id': 'pass',
    'plan': 'yearly',
    'charged_at': '2027-01-09T15:30:00+00:00',
  },
  {
    'expense_id': 'older',
    'plan': 'monthly',
    'charged_at': '2026-12-09T15:30:00+00:00',
  },
];

final yearly = PassCharge(
  plan: PassPlan.yearly,
  chargedAt: DateTime.utc(2027, 1, 9, 15, 30),
);

void main() {
  late FakePostgrest server;
  late SupabaseMoneyRepository money;

  setUp(() async {
    server = await FakePostgrest.start();
    money = SupabaseMoneyRepository(server.client);
  });
  tearDown(() => server.stop());

  /// Answers each target with its rows.
  void answers(Map<String, Object?> byTarget) =>
      server.answer = (request) =>
          (status: 200, body: byTarget[request.target] ?? <Object?>[]);

  Iterable<String> targets() => server.seen.map((request) => request.target);

  test('a one-off\'s six money calls never ask for a group\'s costs', () async {
    const scope = MoneyScope.event(oneOff);
    answers({
      'rpc/mark_paid': {
        'person_id': sam,
        'direction': BalanceSide.youOwe.wire,
        'paid_at': '2027-01-11T18:00:00Z',
        'amount_cents': 1800,
        'share_count': 1,
        'event_titles': ['Cabin weekend'],
      },
      'rpc/undo_mark_paid': 1,
    });
    await money.overview(scope);
    await money.balanceItems(sam, scope);
    final mark = await money.markPaid(sam, BalanceSide.youOwe, scope);
    await money.undoPaid(mark);
    await money.nudge(sam, scope);

    expect(targets().toSet(), {
      'rpc/money_balances',
      'rpc/money_activity',
      'rpc/balance_items',
      'rpc/mark_paid',
      'rpc/undo_mark_paid',
      'rpc/send_balance_nudge',
    });
    for (final request in server.seen) {
      final body = request.body! as Map;
      expect(body['target_event_id'], oneOff, reason: request.target);
      expect(
        body.containsKey('with_group_costs'),
        isFalse,
        reason: request.target,
      );
    }
    expect(mark.passCount, 0);
  });

  test('Activity reads a pass\'s cost, on no event, among the events\'; a row '
      'with no kind is an event\'s', () async {
    Map<String, Object?> row(String id, {String? kind, String? title}) => {
      'expense_id': id,
      'kind': ?kind,
      'event_id': title == null ? null : 'event',
      'event_title': title,
      'payer_id': sam,
      'payer_name': 'Sam',
      'amount_cents': 2499,
      'note': 'Rounds pass',
      'created_at': '2027-01-11T18:00:00Z',
      'people_count': 7,
      'my_share_cents': 357,
      'my_paid_at': null,
      'owed_to_me_cents': 0,
      'unpaid_user_ids': [alex],
    };
    answers({
      'rpc/money_activity': [
        row('pass', kind: 'pass'),
        row('pizza', kind: 'event', title: 'Game night'),
        row('old', title: 'Friendsgiving'),
      ],
    });
    final activity = (await money.overview(
      const MoneyScope.group(usuals),
    )).activity;
    final kinds = {for (final item in activity) item.expenseId: item.kind};
    expect(kinds, {
      'pass': CostKind.pass,
      'pizza': CostKind.event,
      'old': CostKind.event,
    });
    final pass = activity.singleWhere((item) => item.expenseId == 'pass');
    expect(pass.eventId, isNull);
    expect(pass.eventTitle, isNull);
    expect(pass.youOweCents, 357);
    // The list says neither the plan nor the day, so nothing asks.
    expect(targets(), isNot(contains('rpc/pass_split_charges')));
  });

  test('the shares between two say what a pass\'s was for', () async {
    answers({
      'rpc/balance_items': [itemRow('pass'), itemRow('cabin', pass: false)],
      'rpc/pass_split_charges': chargeRows,
    });
    final items = await money.balanceItems(sam, const MoneyScope.group(usuals));
    final byId = {for (final item in items) item.expenseId: item};
    expect(byId['pass']!.kind, CostKind.pass);
    expect(byId['pass']!.passCharge, yearly);
    expect(byId['cabin']!.kind, CostKind.event);
    expect(byId['cabin']!.passCharge, isNull);
    expect(server.seen.last.body, {'target_group_id': usuals});
  });

  test('with no pass among them, nothing more is asked', () async {
    answers({
      'rpc/balance_items': [itemRow('cabin', pass: false)],
    });
    await money.balanceItems(sam, const MoneyScope.group(usuals));
    expect(targets(), ['rpc/balance_items']);
  });

  group('one cost', () {
    Map<String, Object?> expenseRow({required bool pass}) => {
      'id': pass ? 'pass' : 'pizza',
      'event_id': pass ? null : 'game-night',
      'group_id': pass ? usuals : null,
      'payer_id': sam,
      'amount_cents': 2499,
      'note': 'Rounds pass',
      'created_at': '2027-01-11T18:00:00Z',
      'events': pass ? null : {'title': 'Game night'},
    };

    test('a pass\'s, with its charge from its own group', () async {
      answers({
        'expenses': [expenseRow(pass: true)],
        'rpc/pass_split_charges': chargeRows,
      });
      final cost = await money.expense('pass');
      expect(cost.kind, CostKind.pass);
      expect(cost.passCharge, yearly);
      expect(() => cost.eventId, throwsStateError);
      expect(() => cost.eventTitle, throwsStateError);
      expect(server.seen.last.target, 'rpc/pass_split_charges');
      expect(server.seen.last.body, {'target_group_id': usuals});
    });

    test('a pass\'s whose charge isn\'t told is read without it', () async {
      answers({
        'expenses': [expenseRow(pass: true)],
      });
      expect((await money.expense('pass')).passCharge, isNull);
    });

    test('an event\'s asks nothing more', () async {
      answers({
        'expenses': [expenseRow(pass: false)],
      });
      final cost = await money.expense('pizza');
      expect(cost.kind, CostKind.event);
      expect(cost.eventTitle, 'Game night');
      expect(targets(), isNot(contains('rpc/pass_split_charges')));
    });

    test('a plan this build doesn\'t know can\'t be read', () async {
      answers({
        'expenses': [expenseRow(pass: true)],
        'rpc/pass_split_charges': [
          {...chargeRows.first, 'plan': 'weekly'},
        ],
      });
      await expectLater(
        money.expense('pass'),
        throwsA(
          isA<MoneyFailure>().having(
            (f) => f.kind,
            'kind',
            MoneyFailureKind.refused,
          ),
        ),
      );
    });
  });

  test('Mark as paid counts the passes among what it marked', () async {
    answers({
      'rpc/mark_paid': {
        'person_id': sam,
        'direction': BalanceSide.youOwe.wire,
        'paid_at': '2027-01-11T18:00:00Z',
        'amount_cents': 357,
        'share_count': 1,
        'event_titles': <String>[],
        'pass_count': 1,
      },
    });
    final mark = await money.markPaid(
      sam,
      BalanceSide.youOwe,
      const MoneyScope.group(usuals),
    );
    expect(mark.passCount, 1);
    expect(mark.eventTitles, isEmpty);
  });
}
