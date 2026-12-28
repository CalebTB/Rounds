// Passes on Supabase, against a stand-in server: what is asked of plus-1's
// functions and of `group_passes`, and how the answers read.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/plus/pass/pass_failure.dart';
import 'package:rounds/features/plus/pass/supabase_pass_repository.dart';

import '../../../support/fake_clock.dart';
import '../../../support/fake_postgrest.dart';

const _sam = '00000000-0000-4000-8000-000000000001';

const _none = {
  'state': 'none',
  'plan': null,
  'buyer_id': null,
  'buyer_name': null,
  'is_buyer': false,
  'buyer_in_group': false,
  'until': null,
  'renews': false,
  'test': false,
};

const _active = {
  'state': 'active',
  'plan': 'yearly',
  'buyer_id': _sam,
  'buyer_name': 'Sam',
  'is_buyer': true,
  'buyer_in_group': true,
  'until': '2028-01-09T18:00:00.123456+00:00',
  'renews': true,
  'test': false,
};

const _bought = {
  'created_at': '2027-01-09T18:00:00+00:00',
  'expires_at': '2028-01-09T18:00:00.123456+00:00',
  'grace_until': null,
  'revoked_at': null,
};

Matcher _failsAs(PassFailureKind kind) =>
    throwsA(isA<PassFailure>().having((failure) => failure.kind, 'kind', kind));

void main() {
  late FakePostgrest server;
  late SupabasePassRepository passes;
  String? me = _sam;

  setUp(() async {
    me = _sam;
    server = await FakePostgrest.start();
    passes = SupabasePassRepository(
      server.client,
      clock: FakeClock(DateTime.utc(2027, 3, 1, 12)),
      personId: () => me,
    );
  });
  tearDown(() => server.stop());

  void answers(Object plus, [List<Object> rows = const []]) =>
      server.answer = (request) =>
          (status: 200, body: request.target == 'group_passes' ? rows : plus);

  test('a pass is group_plus\' answer, with the day the same pass was '
      'bought', () async {
    answers(_active, [
      {
        'created_at': '2026-01-01T00:00:00+00:00',
        'expires_at': '2026-02-01T00:00:00+00:00',
        'grace_until': null,
        'revoked_at': null,
      },
      _bought,
    ]);

    expect(
      await passes.pass('g1'),
      GroupPass(
        state: PassState.active,
        plan: PassPlan.yearly,
        buyerId: _sam,
        buyerName: 'Sam',
        isBuyer: true,
        buyerInGroup: true,
        until: DateTime.utc(2028, 1, 9, 18, 0, 0, 123, 456),
        renews: true,
        since: DateTime.utc(2027, 1, 9, 18),
      ),
    );
    final asked = server.seen.singleWhere((r) => r.target == 'rpc/group_plus');
    expect(asked.body, {'group_id': 'g1'});
    final read = server.seen.singleWhere((r) => r.target == 'group_passes');
    expect(read.query['group_id'], 'eq.g1');
  });

  test('a group that never had one has none', () async {
    answers(_none);
    expect(await passes.pass('g1'), GroupPass.never);
  });

  test('an answer it doesn\'t know is refused, never a free group', () async {
    answers({..._none, 'state': 'paused'});
    await expectLater(passes.pass('g1'), _failsAs(PassFailureKind.refused));
  });

  test('a purchase starts with the token and the two products', () async {
    answers({'token': 't1', 'slot': 2, 'yearly': 'p.2.y', 'monthly': 'p.2.m'});
    expect(await passes.startPurchase('g1'), (
      token: 't1',
      yearlyId: 'p.2.y',
      monthlyId: 'p.2.m',
    ));
    expect(server.seen.single.target, 'rpc/start_plus_purchase');
    expect(server.seen.single.body, {'group_id': 'g1'});
  });

  test('each refusal is its own kind, and no answer is offline', () async {
    for (final (code, kind) in [
      ('RD094', PassFailureKind.alreadyOn),
      ('RD095', PassFailureKind.noSlot),
      ('RD006', PassFailureKind.notAMember),
      ('RD001', PassFailureKind.notAMember),
      ('XX000', PassFailureKind.refused),
    ]) {
      server.answer = (_) => postgrestError(code);
      await expectLater(passes.startPurchase('g1'), _failsAs(kind));
      await expectLater(passes.pass('g1'), _failsAs(kind));
    }
    server.answer = (_) => postgrestError('RD096');
    await expectLater(
      passes.setTestPass('g1', PassState.active),
      _failsAs(PassFailureKind.testOff),
    );
    await server.goOffline();
    await expectLater(passes.pass('g1'), _failsAs(PassFailureKind.offline));
    await expectLater(passes.paidGroups(), _failsAs(PassFailureKind.offline));
  });

  test('a test pass is set in each state, and taken away with none', () async {
    answers(_none);
    for (final state in PassState.values) {
      await passes.setTestPass('g1', state);
    }
    expect({for (final r in server.seen) r.target}, {'rpc/set_test_plus'});
    expect(
      [for (final r in server.seen) (r.body! as Map)['state']],
      ['off', 'active', 'grace', 'lapsed'],
    );
  });

  test('the groups the person pays for are their own passes that renew and '
      'haven\'t ended, each group once', () async {
    Map<String, Object> row(String id, String name) => {
      'group_id': id,
      'groups': {'name': name},
    };
    answers(_none, [
      row('g1', 'The Usuals'),
      row('g2', 'Climbers'),
      row('g1', 'The Usuals'),
    ]);

    expect(await passes.paidGroups(), [
      (groupId: 'g1', name: 'The Usuals'),
      (groupId: 'g2', name: 'Climbers'),
    ]);
    final query = server.seen.single.query;
    expect(query['select'], 'group_id,groups(name)');
    expect(query['buyer_id'], 'eq.$_sam');
    expect(query['renews'], 'eq.true');
    expect(query['revoked_at'], 'is.null');
    expect(
      query['or'],
      '(expires_at.gt.2027-03-01T12:00:00.000Z,'
      'grace_until.gt.2027-03-01T12:00:00.000Z)',
    );
    expect(query['order'], startsWith('created_at.asc'));
  });

  test('with nobody signed in nothing is asked for', () async {
    me = null;
    await expectLater(
      passes.paidGroups(),
      _failsAs(PassFailureKind.notAMember),
    );
    expect(server.seen, isEmpty);
  });
}
