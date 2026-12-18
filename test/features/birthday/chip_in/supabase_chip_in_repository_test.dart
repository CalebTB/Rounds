// The chip-in repository's requests (bday-3, Part A), against a stand-in
// for Supabase's REST API: which server function each method calls and
// with what, how a chip-in is read, and how each server error code becomes
// a problem the screens can word. The server's own rules are in
// supabase/tests/birthday_chip_in_test.sql.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/birthday/chip_in/data/chip_in_repository.dart';
import 'package:rounds/features/birthday/chip_in/data/supabase_chip_in_repository.dart';
import 'package:rounds/features/money/pay_links.dart';

import '../../../support/fake_postgrest.dart';

const plan = 'aaaaaaaa-0000-4000-8000-000000000001';
const chipInId = 'cccccccc-0000-4000-8000-000000000001';
const sam = '00000000-0000-4000-8000-000000000001';
const jordan = '00000000-0000-4000-8000-000000000002';

Matcher failsWith(ChipInProblem problem) =>
    throwsA(isA<ChipInFailure>().having((f) => f.problem, 'problem', problem));

Map<String, Object?> chipInRow({
  String? venmo = 'jordan-k',
  int? yourCents,
  bool youOrganise = false,
}) => {
  'id': chipInId,
  'plan_id': plan,
  'organiser_id': jordan,
  'organiser_name': 'Jordan',
  'gift': 'Stand mixer',
  'link': 'https://example.com/stand-mixer',
  'target_cents': 22000,
  'venmo': venmo,
  'cashapp': null,
  'zelle': 'jordan@example.com',
  'you_organise': youOrganise,
  'your_cents': yourCents,
  'shares': [
    {
      'person_id': jordan,
      'name': 'Jordan',
      'amount_cents': 4000,
      'paid_at': '2026-12-02T16:00:00+00:00',
    },
    {
      'person_id': sam,
      'name': 'Sam',
      'amount_cents': 3000,
      'paid_at': '2026-12-02T18:00:00.250+00:00',
    },
  ],
};

void main() {
  late FakePostgrest server;
  late SupabaseChipInRepository chipIns;

  setUp(() async {
    server = await FakePostgrest.start();
    chipIns = SupabaseChipInRepository(server.client);
  });
  tearDown(() => server.stop());

  SeenRequest seenAt(String target) =>
      server.seen.singleWhere((request) => request.target == target);

  group('reading a plan\'s chip-in', () {
    test('calls plan_chip_in with the plan and reads its row', () async {
      server.answer = (_) => (status: 200, body: [chipInRow(yourCents: 3000)]);
      final chipIn = await chipIns.forPlan(plan);

      final request = seenAt('rpc/plan_chip_in');
      expect(request.method, 'POST');
      expect(request.body, {'target_plan_id': plan});
      expect(
        chipIn,
        ChipIn(
          id: chipInId,
          planId: plan,
          organiserId: jordan,
          organiserName: 'Jordan',
          gift: 'Stand mixer',
          link: 'https://example.com/stand-mixer',
          targetCents: 22000,
          payLinks: const PayLinks(
            venmo: 'jordan-k',
            zelle: 'jordan@example.com',
          ),
          youOrganise: false,
          yourCents: 3000,
          shares: [
            ChipInShare(
              personId: jordan,
              name: 'Jordan',
              amountCents: 4000,
              paidAt: DateTime.utc(2026, 12, 2, 16),
            ),
            ChipInShare(
              personId: sam,
              name: 'Sam',
              amountCents: 3000,
              paidAt: DateTime.utc(2026, 12, 2, 18, 0, 0, 250),
            ),
          ],
        ),
      );
      expect(chipIn!.paidCents, 7000);
      expect(chipIn.toGoCents, 15000);
      expect(chipIn.othersPaid, isTrue);
    });

    test('no row is no chip-in yet', () async {
      server.answer = (_) => (status: 200, body: <Object?>[]);
      expect(await chipIns.forPlan(plan), isNull);
    });

    test('a plan it can\'t see is not found', () async {
      server.answer = (_) => postgrestError('RD086');
      await expectLater(
        chipIns.forPlan(plan),
        failsWith(ChipInProblem.notFound),
      );
    });

    test('a row it can\'t read is the server not reached', () async {
      server.answer = (_) => (status: 200, body: [<String, Object?>{}]);
      await expectLater(
        chipIns.forPlan(plan),
        failsWith(ChipInProblem.unreachable),
      );
    });
  });

  group('writes call their server function with what they were given', () {
    setUp(() => server.answer = (_) => (status: 204, body: null));

    test('start', () async {
      await chipIns.start(
        plan,
        gift: ' Stand mixer ',
        link: 'example.com',
        targetCents: 22000,
      );
      expect(seenAt('rpc/start_chip_in').body, {
        'target_plan_id': plan,
        'gift': ' Stand mixer ',
        'link': 'example.com',
        'target_cents': 22000,
      });
    });

    test('chip in', () async {
      await chipIns.chipIn(chipInId, 3000);
      expect(seenAt('rpc/chip_in').body, {
        'target_chip_in_id': chipInId,
        'amount_cents': 3000,
      });
    });

    test('undo', () async {
      await chipIns.undo(chipInId);
      expect(seenAt('rpc/undo_chip_in').body, {'target_chip_in_id': chipInId});
    });

    test('change', () async {
      await chipIns.change(chipInId, gift: 'Mixer', targetCents: 24000);
      expect(seenAt('rpc/change_chip_in').body, {
        'target_chip_in_id': chipInId,
        'gift': 'Mixer',
        'link': null,
        'target_cents': 24000,
      });
    });

    test('cancel', () async {
      await chipIns.cancel(chipInId);
      expect(seenAt('rpc/cancel_chip_in').body, {
        'target_chip_in_id': chipInId,
      });
    });
  });

  group('each server error is a problem the screens can word', () {
    for (final (code, problem) in [
      ('RD086', ChipInProblem.notFound),
      ('RD090', ChipInProblem.notFound),
      ('RD001', ChipInProblem.notFound),
      ('42501', ChipInProblem.notFound),
      ('RD091', ChipInProblem.started),
      ('RD092', ChipInProblem.notOrganiser),
      ('RD093', ChipInProblem.othersPaid),
      ('23514', ChipInProblem.refused),
      ('XX000', ChipInProblem.unreachable),
    ]) {
      test('a $code is $problem', () async {
        server.answer = (_) => postgrestError(code);
        await expectLater(chipIns.chipIn(chipInId, 100), failsWith(problem));
      });
    }

    test('no connection is unreachable', () async {
      await server.goOffline();
      await expectLater(
        chipIns.cancel(chipInId),
        failsWith(ChipInProblem.unreachable),
      );
    });
  });
}
