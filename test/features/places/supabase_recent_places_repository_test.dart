// The recent places repository's one request, against a stand-in for
// Supabase's REST API: which events it asks for, how it reads them, and
// that anything going wrong is one failure the sheet can step past.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/places/recent_place.dart';
import 'package:rounds/features/places/recent_places_repository.dart';
import 'package:rounds/features/places/supabase_recent_places_repository.dart';

import '../../support/fake_postgrest.dart';

const usuals = '7c1f0c2e-5a44-4a53-9d0b-0f6f3f6d2a11';

void main() {
  late FakePostgrest server;
  late SupabaseRecentPlacesRepository places;

  setUp(() async {
    server = await FakePostgrest.start();
    places = SupabaseRecentPlacesRepository(server.client);
  });
  tearDown(() => server.stop());

  test('asks for the group’s events that have a place and aren’t cancelled, '
      'the newest made first', () async {
    server.answer = (_) => (status: 200, body: <Object?>[]);
    await places.used(usuals, limit: 50);

    final request = server.seen.single;
    expect(request.method, 'GET');
    expect(request.target, 'events');
    expect(request.query, {
      'select': 'place_name,address,created_at',
      'group_id': 'eq.$usuals',
      'status': 'neq.cancelled',
      'or': '(place_name.not.is.null,address.not.is.null)',
      'order': 'created_at.desc.nullslast,id.asc.nullslast',
      'limit': '50',
    });
  });

  test('reads each event’s place and when it was made, in the order '
      'given', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {
          'place_name': 'The Alibi',
          'address': '40 Dock Road, Springfield',
          'created_at': '2026-12-03T18:00:00+00:00',
        },
        {
          'place_name': 'Riverside Park',
          'address': null,
          'created_at': '2026-12-02T18:00:00+00:00',
        },
        {
          'place_name': null,
          'address': '9 Elm Street',
          'created_at': '2026-12-01T18:00:00+00:00',
        },
      ],
    );

    expect(await places.used(usuals, limit: 50), [
      RecentPlace(
        name: 'The Alibi',
        address: '40 Dock Road, Springfield',
        usedAt: DateTime.utc(2026, 12, 3, 18),
      ),
      RecentPlace(
        name: 'Riverside Park',
        usedAt: DateTime.utc(2026, 12, 2, 18),
      ),
      RecentPlace(
        address: '9 Elm Street',
        usedAt: DateTime.utc(2026, 12, 1, 18),
      ),
    ]);
  });

  test('a group with no places has none', () async {
    server.answer = (_) => (status: 200, body: <Object?>[]);
    expect(await places.used(usuals, limit: 50), isEmpty);
  });

  test('a refusal from the server is a places failure', () async {
    server.answer = (_) => postgrestError('42501', status: 403);
    await expectLater(
      places.used(usuals, limit: 50),
      throwsA(isA<PlacesFailure>()),
    );
  });

  test('no connection is a places failure', () async {
    await server.goOffline();
    await expectLater(
      places.used(usuals, limit: 50),
      throwsA(isA<PlacesFailure>()),
    );
  });
}
