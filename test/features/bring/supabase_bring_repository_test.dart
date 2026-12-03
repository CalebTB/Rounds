// The bring list repository's requests, against a stand-in for Supabase's
// REST API: what it reads (the event's group and host, and its things,
// naming every column), the order it hands the tiles, the server
// functions' arguments and the rows they return, and how each server error
// code becomes a problem the screen can word, the same in every method.
//
// The stand-in answers as PostgREST does (see the events repository's
// test): an error is its HTTP status with `{code, message, details,
// hint}`, where code is the SQLSTATE.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/bring/data/bring_failure.dart';
import 'package:rounds/features/bring/data/supabase_bring_repository.dart';
import 'package:rounds/features/bring/models/slot.dart';

import '../../support/fake_postgrest.dart';

const sam = '00000000-0000-4000-8000-000000000001';
const jordan = '00000000-0000-4000-8000-000000000002';
const alex = '00000000-0000-4000-8000-000000000003';
const usuals = '9d460062-8d47-4ff3-b788-e9a7bcbd8eb5';
const dinner = '4b0c2a8e-6f1d-4e8a-9c3b-2d7e5f9a1b6c';
const pie = '11111111-1111-4111-8111-111111111111';
const rolls = '22222222-2222-4222-8222-222222222222';
const salad = '33333333-3333-4333-8333-333333333333';

Matcher failsWith(BringProblem problem) =>
    throwsA(isA<BringFailure>().having((f) => f.problem, 'problem', problem));

Map<String, Object?> slotRow(
  String id,
  String label, {
  required String at,
  String addedBy = sam,
  String? claimedBy,
  String? claimedAt,
}) => {
  'id': id,
  'event_id': dinner,
  'label': label,
  'added_by': addedBy,
  'created_at': at,
  'claimed_by': claimedBy,
  'claimed_at': claimedAt,
};

/// Sam hosts dinner. Pie is the oldest and Alex claims it, rolls are open,
/// and Jordan claims the salad.
final rows = [
  slotRow(
    pie,
    'Pie',
    at: '2026-12-01T18:00:00+00:00',
    claimedBy: alex,
    claimedAt: '2026-12-01T19:00:00+00:00',
  ),
  slotRow(rolls, 'Rolls', at: '2026-12-01T18:05:00+00:00', addedBy: jordan),
  slotRow(
    salad,
    'Salad',
    at: '2026-12-01T18:10:00+00:00',
    claimedBy: jordan,
    claimedAt: '2026-12-01T19:30:00+00:00',
  ),
];

Answer Function(SeenRequest) byTarget({
  List<Object?>? events,
  List<Object?>? slots,
}) =>
    (request) => switch (request.target) {
      'events' => (
        status: 200,
        body:
            events ??
            [
              {'group_id': usuals, 'creator_id': sam},
            ],
      ),
      'slots' => (status: 200, body: slots ?? rows),
      _ => (status: 404, body: null),
    };

void main() {
  late FakePostgrest server;
  late SupabaseBringRepository bring;

  setUp(() async {
    server = await FakePostgrest.start();
    bring = SupabaseBringRepository(server.client);
  });
  tearDown(() => server.stop());

  SeenRequest seenAt(String target) =>
      server.seen.singleWhere((request) => request.target == target);

  group('load', () {
    test('reads the event\'s group and host as a list of at most one, and '
        'its things oldest first, naming every column', () async {
      server.answer = byTarget();
      await bring.load(dinner, personId: jordan);

      final event = seenAt('events');
      expect(event.method, 'GET');
      expect(event.query['select'], 'group_id,creator_id');
      expect(event.query['id'], 'eq.$dinner');
      expect(event.query['limit'], '1');

      final slots = seenAt('slots');
      expect(slots.method, 'GET');
      expect(
        slots.query['select'],
        'id,event_id,label,added_by,created_at,claimed_by,claimed_at',
      );
      expect(slots.query['select'], isNot(contains('*')));
      expect(slots.query['event_id'], 'eq.$dinner');
      expect(slots.query['order'], 'created_at.asc.nullslast,id.asc.nullslast');
    });

    test('hands the tiles yours first, then open, then claimed', () async {
      server.answer = byTarget();
      final list = await bring.load(dinner, personId: jordan);

      expect(list.eventId, dinner);
      expect(list.groupId, usuals);
      expect(list.hostId, sam);
      expect(list.personId, jordan);
      expect(list.isHost, isFalse);
      expect([for (final s in list.slots) s.id], [salad, rolls, pie]);
      expect(list.mine?.id, salad);
      expect(list.claimed, 2);
      expect(list.total, 3);
    });

    test('reads every field of a thing', () async {
      server.answer = byTarget();
      final list = await bring.load(dinner, personId: sam);

      expect(
        list.slots.firstWhere((s) => s.id == pie),
        Slot(
          id: pie,
          eventId: dinner,
          label: 'Pie',
          addedBy: sam,
          createdAt: DateTime.utc(2026, 12, 1, 18),
          claimedBy: alex,
          claimedAt: DateTime.utc(2026, 12, 1, 19),
        ),
      );
      expect(list.slots.firstWhere((s) => s.id == rolls).isOpen, isTrue);
    });

    test('an empty list is empty', () async {
      server.answer = byTarget(slots: const []);
      final list = await bring.load(dinner, personId: sam);
      expect(list.isEmpty, isTrue);
      expect(list.isHost, isTrue);
    });

    test('an event the caller can\'t see is notFound', () async {
      // Row-level security hides the event and its things from anyone
      // outside its group.
      server.answer = byTarget(events: const [], slots: const []);
      await expectLater(
        bring.load(dinner, personId: alex),
        failsWith(BringProblem.notFound),
      );
    });

    test('an error on the things alone is still read by its code', () async {
      server.answer = (request) => request.target == 'slots'
          ? postgrestError('42501', status: 403)
          : byTarget()(request);
      await expectLater(
        bring.load(dinner, personId: jordan),
        failsWith(BringProblem.refused),
      );
    });
  });

  group('the server functions', () {
    test(
      'add sends the event and the name trimmed, and reads the row',
      () async {
        final row = slotRow(salad, 'Salad', at: '2026-12-01T18:10:00+00:00');
        server.answer = (_) => (status: 200, body: row);
        final saved = await bring.add(dinner, '  Salad ');

        final request = server.seen.single;
        expect(request.method, 'POST');
        expect(request.target, 'rpc/add_slot');
        expect(request.body, {'slot_event_id': dinner, 'slot_label': 'Salad'});
        expect(saved.id, salad);
        expect(saved.label, 'Salad');
        expect(saved.isOpen, isTrue);
      },
    );

    test('claim sends the thing and reads the claimed row', () async {
      final row = slotRow(
        rolls,
        'Rolls',
        at: '2026-12-01T18:05:00+00:00',
        addedBy: jordan,
        claimedBy: alex,
        claimedAt: '2026-12-01T20:00:00+00:00',
      );
      server.answer = (_) => (status: 200, body: row);
      final saved = await bring.claim(rolls);

      final request = server.seen.single;
      expect(request.target, 'rpc/claim_slot');
      expect(request.body, {'target_slot_id': rolls});
      expect(saved.claimedBy, alex);
      expect(saved.claimedAt, DateTime.utc(2026, 12, 1, 20));
    });

    test('a row that arrives as a list of one reads the same', () async {
      final row = slotRow(rolls, 'Rolls', at: '2026-12-01T18:05:00+00:00');
      server.answer = (_) => (status: 200, body: [row]);
      expect((await bring.claim(rolls)).id, rolls);
    });

    test('undo calls unclaim_slot', () async {
      server.answer = (_) => (status: 204, body: null);
      await bring.undo(salad);
      final request = server.seen.single;
      expect(request.target, 'rpc/unclaim_slot');
      expect(request.body, {'target_slot_id': salad});
    });

    test('remove calls remove_slot', () async {
      server.answer = (_) => (status: 204, body: null);
      await bring.remove(pie);
      final request = server.seen.single;
      expect(request.target, 'rpc/remove_slot');
      expect(request.body, {'target_slot_id': pie});
    });
  });

  group('every server error code is one problem, in every method', () {
    final calls = <String, Future<void> Function(SupabaseBringRepository)>{
      'load': (b) => b.load(dinner, personId: jordan),
      'add': (b) => b.add(dinner, 'Salad'),
      'claim': (b) => b.claim(rolls),
      'undo': (b) => b.undo(salad),
      'remove': (b) => b.remove(pie),
    };

    for (final (code, status, problem) in [
      ('RD041', 400, BringProblem.taken),
      ('RD042', 400, BringProblem.alreadyClaimed),
      ('RD043', 400, BringProblem.notYours),
      ('RD015', 400, BringProblem.cancelled),
      ('RD039', 400, BringProblem.off),
      ('RD040', 400, BringProblem.notFound),
      ('RD007', 400, BringProblem.notFound),
      ('RD001', 400, BringProblem.notFound),
      ('RD044', 400, BringProblem.tooMany),
      ('23514', 400, BringProblem.badLabel),
      ('42501', 403, BringProblem.refused),
      ('42501', 401, BringProblem.refused),
      ('XX000', 500, BringProblem.unreachable),
      ('PGRST000', 503, BringProblem.unreachable),
    ]) {
      for (final MapEntry(key: name, value: call) in calls.entries) {
        test('$code with a $status is ${problem.name} in $name', () async {
          server.answer = (_) => postgrestError(code, status: status);
          await expectLater(call(bring), failsWith(problem));
        });
      }
    }

    for (final MapEntry(key: name, value: call) in calls.entries) {
      test('no connection is the server not reached in $name', () async {
        await server.goOffline();
        await expectLater(call(bring), failsWith(BringProblem.unreachable));
      });
    }
  });
}
