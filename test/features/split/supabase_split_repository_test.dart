// The split offers' repository against a stand-in for Supabase's REST API
// (money-1, Part C): how `my_split_offers` rows are read, the call
// `close_split_offer` makes, and how each server error code becomes a
// money failure, by the code alone.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/split/came_person.dart';
import 'package:rounds/features/split/split_offer.dart';
import 'package:rounds/features/split/split_repository.dart';
import 'package:rounds/features/split/supabase_split_repository.dart';

import '../../support/fake_postgrest.dart';

const tacoNight = '4b0c2a8e-6f1d-4e8a-9c3b-2d7e5f9a1b6c';
const oneOff = '7e3f1c2d-8a9b-4c5d-a6e7-f8091a2b3c4d';
const usuals = '2a1b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d';
const sam = '00000000-0000-4000-8000-000000000001';
const jordan = '00000000-0000-4000-8000-000000000002';
const robin = '00000000-0000-4000-8000-0000000000a8';

Matcher failsWith(MoneyFailureKind kind) =>
    throwsA(isA<MoneyFailure>().having((f) => f.kind, 'kind', kind));

void main() {
  late FakePostgrest server;
  late SupabaseSplitRepository splits;

  setUp(() async {
    server = await FakePostgrest.start();
    splits = SupabaseSplitRepository(server.client);
  });
  tearDown(() => server.stop());

  group('offers', () {
    test('calls my_split_offers and reads each row, in the order sent, who '
        'came in theirs', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {
            'event_id': tacoNight,
            'group_id': usuals,
            'title': 'Taco night',
            'ends_at': '2026-11-28T06:00:00+00:00',
            'cost_per_head_cents': 1500,
            'total_cents': 0,
            'came': [
              {
                'user_id': sam,
                'display_name': 'Sam',
                'avatar_path': '$sam/face.jpg',
                'is_host': true,
              },
              {
                'user_id': jordan,
                'display_name': 'Jordan',
                'avatar_path': null,
                'is_host': false,
              },
              {
                'user_id': robin,
                'display_name': 'Robin',
                'avatar_path': null,
                'is_host': false,
              },
            ],
          },
          {
            'event_id': oneOff,
            'group_id': null,
            'title': 'Book club',
            'ends_at': '2026-11-26T06:00:00Z',
            'cost_per_head_cents': null,
            'total_cents': 0,
            'came': [
              {
                'user_id': sam,
                'display_name': 'Sam',
                'avatar_path': null,
                'is_host': true,
              },
              {
                'user_id': jordan,
                'display_name': 'Jordan',
                'avatar_path': null,
                'is_host': false,
              },
            ],
          },
        ],
      );

      final offers = await splits.offers();

      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.target, 'rpc/my_split_offers');
      expect(offers, [
        SplitOffer(
          eventId: tacoNight,
          groupId: usuals,
          title: 'Taco night',
          endsAt: DateTime.utc(2026, 11, 28, 6),
          came: const [
            CamePerson(id: sam, name: 'Sam', isHost: true),
            CamePerson(id: jordan, name: 'Jordan', isHost: false),
            CamePerson(id: robin, name: 'Robin', isHost: false),
          ],
        ),
        SplitOffer(
          eventId: oneOff,
          groupId: null,
          title: 'Book club',
          endsAt: DateTime.utc(2026, 11, 26, 6),
          came: const [
            CamePerson(id: sam, name: 'Sam', isHost: true),
            CamePerson(id: jordan, name: 'Jordan', isHost: false),
          ],
        ),
      ]);
      expect(offers.first.endsAt.isUtc, isTrue);
    });

    test('none is an empty list', () async {
      server.answer = (_) => (status: 200, body: <Object>[]);
      expect(await splits.offers(), isEmpty);
    });

    test('a row it can\'t read is refused', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'event_id': tacoNight, 'title': 'Taco night'},
        ],
      );
      await expectLater(splits.offers(), failsWith(MoneyFailureKind.refused));
    });

    test('RD001 is notMember, by the code alone', () async {
      server.answer = (_) => postgrestError('RD001', message: 'event_not_found');
      await expectLater(
        splits.offers(),
        failsWith(MoneyFailureKind.notMember),
      );
    });

    test('no connection is offline', () async {
      await server.goOffline();
      await expectLater(splits.offers(), failsWith(MoneyFailureKind.offline));
    });
  });

  group('closeOffer', () {
    test('calls close_split_offer with the event', () async {
      server.answer = (_) => (status: 204, body: null);
      await splits.closeOffer(tacoNight);

      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.target, 'rpc/close_split_offer');
      expect(request.body, {'event_id': tacoNight});
    });

    final codes = {
      'RD007': MoneyFailureKind.notFound,
      'RD001': MoneyFailureKind.notMember,
      '42501': MoneyFailureKind.notMember,
      'PGRST301': MoneyFailureKind.refused,
    };
    for (final MapEntry(key: code, value: kind) in codes.entries) {
      test('$code is ${kind.name}, by the code alone', () async {
        server.answer = (_) => postgrestError(code, message: 'not_signed_in');
        await expectLater(splits.closeOffer(tacoNight), failsWith(kind));
      });
    }

    test('no connection is offline', () async {
      await server.goOffline();
      await expectLater(
        splits.closeOffer(tacoNight),
        failsWith(MoneyFailureKind.offline),
      );
    });
  });
}
