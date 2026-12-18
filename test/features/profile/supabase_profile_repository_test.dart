// The profile repository's requests, against a stand-in for Supabase's
// REST API: named columns only (nobody can select birth_year), nothing
// read back, and a second save changing the row rather than failing.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:rounds/features/profile/profile_repository.dart';
import 'package:rounds/features/profile/supabase_profile_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_postgrest.dart';

const taylor = '00000000-0000-4000-8000-000000000007';

void main() {
  late FakePostgrest server;
  late SupabaseProfileRepository profiles;

  setUp(() async {
    server = await FakePostgrest.start();
    profiles = SupabaseProfileRepository(server.client);
  });
  tearDown(() => server.stop());

  group('hasProfile', () {
    test('asks for the id and the birth month, never select *', () async {
      server.answer = (_) => (status: 200, body: []);
      expect(await profiles.hasProfile(taylor), isFalse);

      final request = server.seen.single;
      expect(request.method, 'GET');
      expect(request.target, 'profiles');
      expect(request.query['select'], 'id,birth_month');
      expect(request.query['id'], 'eq.$taylor');
      // A list of at most one, not `.maybeSingle()`, so an error keeps its
      // SQLSTATE.
      expect(request.query['limit'], '1');
    });

    test('is true once the row is there, with its birthday', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'id': taylor, 'birth_month': 3},
        ],
      );
      expect(await profiles.hasProfile(taylor), isTrue);
    });

    test('a row made on the website, with no birthday yet, is not one '
        '(Sprint 18)', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'id': taylor, 'birth_month': null},
        ],
      );
      expect(await profiles.hasProfile(taylor), isFalse);
    });

    test('a refused read keeps its SQLSTATE, not its HTTP status', () async {
      server.answer = (_) => postgrestError(
        '42501',
        status: 401,
        message: 'permission denied for table profiles',
      );
      await expectLater(
        profiles.hasProfile(taylor),
        throwsA(
          isA<PostgrestException>().having((e) => e.code, 'code', '42501'),
        ),
      );
    });
  });

  group('saveProfile', () {
    final draft = ProfileDraft(
      firstName: '  Taylor ',
      birthMonth: 2,
      birthDay: 29,
      birthYear: 2000,
    );

    test(
      'inserts the trimmed name and birthday, and reads nothing back',
      () async {
        await profiles.saveProfile(taylor, draft);

        final request = server.seen.single;
        expect(request.method, 'POST');
        expect(request.target, 'profiles');
        expect(request.query.containsKey('select'), isFalse);
        expect(
          request.header('prefer') ?? '',
          isNot(contains('representation')),
        );
        expect(request.body, {
          'id': taylor,
          'display_name': 'Taylor',
          'birth_month': 2,
          'birth_day': 29,
          'birth_year': 2000,
        });
      },
    );

    test('sends no year as null, so a year taken off is cleared', () async {
      await profiles.saveProfile(
        taylor,
        ProfileDraft(firstName: 'Taylor', birthMonth: 3, birthDay: 9),
      );
      expect((server.seen.single.body! as Map)['birth_year'], isNull);
    });

    test('a second save, back from Join, updates the row', () async {
      server.answer = (request) => request.method == 'POST'
          ? postgrestError('23505', status: 409)
          : (status: 204, body: null);

      await profiles.saveProfile(taylor, draft);

      expect(server.seen.map((r) => r.method), ['POST', 'PATCH']);
      final update = server.seen.last;
      expect(update.target, 'profiles');
      expect(update.query['id'], 'eq.$taylor');
      expect(update.query.containsKey('select'), isFalse);
      expect(update.body, {
        'display_name': 'Taylor',
        'birth_month': 2,
        'birth_day': 29,
        'birth_year': 2000,
      });
    });

    test('a refused value is a refused save', () async {
      server.answer = (_) => postgrestError('23514');
      await expectLater(
        profiles.saveProfile(taylor, draft),
        throwsA(
          isA<ProfileSaveFailure>().having(
            (f) => f.problem,
            'problem',
            ProfileSaveProblem.refused,
          ),
        ),
      );
    });

    test('a refused update is a refused save too', () async {
      server.answer = (request) => request.method == 'POST'
          ? postgrestError('23505', status: 409)
          : postgrestError('23514');
      await expectLater(
        profiles.saveProfile(taylor, draft),
        throwsA(
          isA<ProfileSaveFailure>().having(
            (f) => f.problem,
            'problem',
            ProfileSaveProblem.refused,
          ),
        ),
      );
    });

    test('anything else is the server not reached', () async {
      server.answer = (_) => postgrestError('42501', status: 403);
      await expectLater(
        profiles.saveProfile(taylor, draft),
        throwsA(
          isA<ProfileSaveFailure>().having(
            (f) => f.problem,
            'problem',
            ProfileSaveProblem.unreachable,
          ),
        ),
      );
    });
  });

  test('no connection is the server not reached', () async {
    await server.goOffline();
    await expectLater(
      profiles.saveProfile(
        taylor,
        ProfileDraft(firstName: 'Taylor', birthMonth: 1, birthDay: 1),
      ),
      throwsA(
        isA<ProfileSaveFailure>().having(
          (f) => f.problem,
          'problem',
          ProfileSaveProblem.unreachable,
        ),
      ),
    );
  });
}
