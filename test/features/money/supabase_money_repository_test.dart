// Money's per-group requests (Sprint 16), against a stand-in for
// Supabase's REST API: the overview, the shares between two people, Mark
// as paid, its Undo and Nudge each call Sprint 16's overload with
// target_group_id, never the group-less v1 function; Undo goes to the
// group the mark was made in; and RD006 reads as notMember.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/money/money_scope.dart';
import 'package:rounds/features/money/balance_side.dart';
import 'package:rounds/features/money/money_failure.dart';
import 'package:rounds/features/money/supabase_money_repository.dart';

import '../../support/fake_postgrest.dart';

const usuals = '5c1d3b9f-7e2a-4f9b-8d0c-3e8f6a0b2c5d';
const climbers = '8a2e4c6f-1b3d-4e5f-9a7b-0c2d4e6f8a1b';
const jordan = '00000000-0000-4000-8000-000000000002';

void main() {
  late FakePostgrest server;
  late SupabaseMoneyRepository money;

  setUp(() async {
    server = await FakePostgrest.start();
    money = SupabaseMoneyRepository(server.client);
  });
  tearDown(() => server.stop());

  SeenRequest seenAt(String target) =>
      server.seen.singleWhere((request) => request.target == target);

  test('the overview reads both lists for the group', () async {
    server.answer = (_) => (status: 200, body: <Object?>[]);
    await money.overview(MoneyScope.group(usuals));
    expect(seenAt('rpc/money_balances').body, {
      'target_group_id': usuals,
      'with_group_costs': true,
    });
    expect(seenAt('rpc/money_activity').body, {
      'target_group_id': usuals,
      'with_group_costs': true,
    });
  });

  test('the shares between two are read in the group', () async {
    server.answer = (_) => (status: 200, body: <Object?>[]);
    await money.balanceItems(jordan, MoneyScope.group(usuals));
    expect(seenAt('rpc/balance_items').body, {
      'person_id': jordan,
      'target_group_id': usuals,
      'with_group_costs': true,
    });
  });

  test('Mark as paid sends the group, and its Undo goes back to it', () async {
    server.answer = (_) => (
      status: 200,
      body: {
        'person_id': jordan,
        'direction': 'i_owe',
        'paid_at': '2026-12-07T18:00:00Z',
        'amount_cents': 1800,
        'share_count': 1,
        'event_titles': ['Friendsgiving'],
      },
    );
    final mark = await money.markPaid(
      jordan,
      BalanceSide.youOwe,
      MoneyScope.group(climbers),
    );
    expect(mark.groupId, climbers);
    expect(seenAt('rpc/mark_paid').body, {
      'person_id': jordan,
      'direction': BalanceSide.youOwe.wire,
      'target_group_id': climbers,
      'with_group_costs': true,
    });

    server.answer = (_) => (status: 200, body: 1);
    await money.undoPaid(mark);
    expect(seenAt('rpc/undo_mark_paid').body, {
      'person_id': jordan,
      'direction': BalanceSide.youOwe.wire,
      'paid_at': mark.paidAt.toIso8601String(),
      'target_group_id': climbers,
      'with_group_costs': true,
    });
  });

  test('Nudge sends the group', () async {
    server.answer = (_) => (status: 204, body: null);
    await money.nudge(jordan, MoneyScope.group(usuals));
    expect(seenAt('rpc/send_balance_nudge').body, {
      'person_id': jordan,
      'target_group_id': usuals,
      'with_group_costs': true,
    });
  });

  test('a group the caller isn\'t in is notMember', () async {
    server.answer = (_) => postgrestError('RD006', message: 'not_a_member');
    await expectLater(
      money.overview(MoneyScope.group(climbers)),
      throwsA(
        isA<MoneyFailure>().having(
          (f) => f.kind,
          'kind',
          MoneyFailureKind.notMember,
        ),
      ),
    );
  });
}
