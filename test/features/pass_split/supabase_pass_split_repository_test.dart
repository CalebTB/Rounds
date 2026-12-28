// Splitting what Rounds+ cost against a stand-in for Supabase's REST API
// (plus-3, Part B): what each call sends, how the answers are read, and how
// each server error code becomes a failure, by the code alone.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/pass_split/pass_cost.dart';
import 'package:rounds/features/pass_split/pass_split_failure.dart';
import 'package:rounds/features/pass_split/supabase_pass_split_repository.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';

import '../../support/fake_postgrest.dart';

const usuals = '2a1b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d';
const charge = '4b0c2a8e-6f1d-4e8a-9c3b-2d7e5f9a1b6c';
const expense = '7e3f1c2d-8a9b-4c5d-a6e7-f8091a2b3c4d';
const sam = '00000000-0000-4000-8000-000000000001';
const jordan = '00000000-0000-4000-8000-000000000002';

Matcher failsWith(PassSplitFailureKind kind) =>
    throwsA(isA<PassSplitFailure>().having((f) => f.kind, 'kind', kind));

void main() {
  late FakePostgrest server;
  late SupabasePassSplitRepository passes;
  String? me;

  setUp(() async {
    server = await FakePostgrest.start();
    me = sam;
    passes = SupabasePassSplitRepository(server.client, personId: () => me);
  });
  tearDown(() => server.stop());

  Map<String, Object?> costRow({String state = 'open', String? expenseId}) => {
    'charge_id': charge,
    'plan': 'yearly',
    'amount_cents': 2499,
    'currency': 'USD',
    'state': state,
    'expense_id': expenseId,
    'can_unsplit': expenseId != null,
  };

  group('cost', () {
    test('asks pass_cost for the group and reads an open charge', () async {
      server.answer = (_) => (status: 200, body: costRow());
      final cost = (await passes.cost(usuals))!;
      expect(server.seen.single.target, 'rpc/pass_cost');
      expect(server.seen.single.body, {'target_group_id': usuals});
      expect(cost.chargeId, charge);
      expect(cost.buyerId, sam);
      expect(cost.plan, PassPlan.yearly);
      expect(cost.amountCents, 2499);
      expect(cost.isOpen, isTrue);
      expect(cost.shares, isEmpty);
    });

    test('a split one comes with its shares, and who paid', () async {
      server.answer = (request) => request.target == 'rpc/pass_cost'
          ? (status: 200, body: costRow(state: 'split', expenseId: expense))
          : (
              status: 200,
              body: [
                {
                  'user_id': sam,
                  'amount_cents': 1250,
                  'paid_at': '2026-11-28T18:00:00+00:00',
                },
                {'user_id': jordan, 'amount_cents': 1249, 'paid_at': null},
              ],
            );
      final cost = (await passes.cost(usuals))!;
      expect(server.seen.last.target, 'expense_shares');
      expect(server.seen.last.query['expense_id'], 'eq.$expense');
      expect(cost.state, PassCostState.split);
      expect(cost.expenseId, expense);
      expect(cost.canUnsplit, isTrue);
      expect(cost.peopleCount, 2);
      expect(cost.othersPaidCount, 0);
      expect(cost.unpaidCents, 1249);
    });

    test('is null for someone who paid nothing', () async {
      server.answer = (_) => (status: 200, body: null);
      expect(await passes.cost(usuals), isNull);
    });

    test('asks nothing with nobody signed in', () async {
      me = null;
      await expectLater(
        passes.cost(usuals),
        failsWith(PassSplitFailureKind.notFound),
      );
      expect(server.seen, isEmpty);
    });

    test('an answer it can\'t read is refused', () async {
      server.answer = (_) => (status: 200, body: costRow(state: 'lost'));
      await expectLater(
        passes.cost(usuals),
        failsWith(PassSplitFailureKind.refused),
      );
    });
  });

  group('groupOfCost', () {
    test('is the group of the cost', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'group_id': usuals},
        ],
      );
      expect(await passes.groupOfCost(expense), usuals);
      expect(server.seen.single.target, 'expenses');
      expect(server.seen.single.query['id'], 'eq.$expense');
    });

    test('is null for an event\'s cost, and for one that is gone', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'group_id': null},
        ],
      );
      expect(await passes.groupOfCost(expense), isNull);
      server.answer = (_) => (status: 200, body: <Object>[]);
      expect(await passes.groupOfCost(expense), isNull);
    });
  });

  test('asks reads each charge waiting, with last time\'s people', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {
          'charge_id': charge,
          'group_id': usuals,
          'group_name': 'The Usuals',
          'plan': 'monthly',
          'amount_cents': 299,
          'currency': 'USD',
          'charged_at': '2026-11-28T15:00:00+00:00',
          'renewal': true,
          'last_user_ids': [sam, jordan],
          'last_people_count': 3,
        },
      ],
    );
    final ask = (await passes.asks()).single;
    expect(server.seen.single.target, 'rpc/pass_split_asks');
    expect(ask.chargeId, charge);
    expect(ask.groupId, usuals);
    expect(ask.plan, PassPlan.monthly);
    expect(ask.amountCents, 299);
    expect(ask.chargedAt, DateTime.utc(2026, 11, 28, 15));
    expect(ask.renewal, isTrue);
    expect(ask.lastPersonIds, [sam, jordan]);
    expect(ask.lastPeopleCount, 3);
  });

  test('split sends everyone\'s share and returns the cost', () async {
    server.answer = (_) => (status: 200, body: {'id': expense});
    expect(await passes.split(charge, {sam: 1250, jordan: 1249}), expense);
    expect(server.seen.single.target, 'rpc/split_pass_cost');
    expect(server.seen.single.body, {
      'charge_id': charge,
      'shares': [
        {'user_id': sam, 'amount_cents': 1250},
        {'user_id': jordan, 'amount_cents': 1249},
      ],
    });
  });

  test('unsplit and closeAsk send the charge', () async {
    server.answer = (_) => (status: 204, body: null);
    await passes.unsplit(charge);
    await passes.closeAsk(charge);
    expect(
      [for (final request in server.seen) request.target],
      ['rpc/unsplit_pass_cost', 'rpc/close_pass_split_ask'],
    );
    for (final request in server.seen) {
      expect(request.body, {'charge_id': charge});
    }
  });

  for (final (code, kind) in const [
    ('RD001', PassSplitFailureKind.notFound),
    ('RD006', PassSplitFailureKind.notFound),
    ('RD106', PassSplitFailureKind.notFound),
    ('RD107', PassSplitFailureKind.closed),
    ('RD108', PassSplitFailureKind.alreadySplit),
    ('RD109', PassSplitFailureKind.notSplit),
    ('RD034', PassSplitFailureKind.sharePaid),
    ('RD023', PassSplitFailureKind.memberGone),
    ('RD035', PassSplitFailureKind.refused),
    ('RD047', PassSplitFailureKind.refused),
    ('23514', PassSplitFailureKind.refused),
  ]) {
    test('$code is ${kind.name}, by the code alone', () async {
      server.answer = (_) => postgrestError(code, message: 'share_paid');
      await expectLater(passes.split(charge, {sam: 1}), failsWith(kind));
    });
  }

  test('no connection is offline', () async {
    await server.goOffline();
    await expectLater(
      passes.unsplit(charge),
      failsWith(PassSplitFailureKind.offline),
    );
  });
}
