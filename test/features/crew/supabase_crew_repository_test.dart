// The crew repository's requests, against a stand-in for Supabase's REST
// API: which tables and server functions it asks, that it names the
// profile columns it reads (never birth_year), and how each server error
// code becomes a problem the screens can word.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/crew/group_invite.dart';
import 'package:rounds/features/crew/supabase_crew_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_postgrest.dart';

const sam = '00000000-0000-4000-8000-000000000001';
const jordan = '00000000-0000-4000-8000-000000000002';
const usuals = '9d460062-8d47-4ff3-b788-e9a7bcbd8eb5';

Matcher failsWith(CrewProblem problem) =>
    throwsA(isA<CrewFailure>().having((f) => f.problem, 'problem', problem));

void main() {
  late FakePostgrest server;
  late SupabaseCrewRepository crew;

  setUp(() async {
    server = await FakePostgrest.start();
    crew = SupabaseCrewRepository(server.client);
  });
  tearDown(() => server.stop());

  group('myGroupId', () {
    test('reads the active membership only', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'group_id': usuals},
        ],
      );
      expect(await crew.myGroupId(sam), usuals);

      final request = server.seen.single;
      expect(request.target, 'memberships');
      expect(request.query['select'], 'group_id');
      expect(request.query['user_id'], 'eq.$sam');
      expect(request.query['left_at'], 'is.null');
      // A list of at most one, not `.maybeSingle()`, so an error keeps its
      // SQLSTATE.
      expect(request.query['limit'], '1');
    });

    test('is null with no group', () async {
      server.answer = (_) => (status: 200, body: []);
      expect(await crew.myGroupId(sam), isNull);
    });

    test('a refused read keeps its SQLSTATE, not its HTTP status', () async {
      server.answer = (_) => postgrestError(
        '42501',
        status: 401,
        message: 'permission denied for table memberships',
      );
      await expectLater(
        crew.myGroupId(sam),
        throwsA(
          isA<PostgrestException>().having((e) => e.code, 'code', '42501'),
        ),
      );
    });
  });

  group('group', () {
    setUp(() {
      server.answer = (request) => request.target == 'groups'
          ? (
              status: 200,
              body: {'id': usuals, 'name': 'The Usuals', 'owner_id': sam},
            )
          : (
              status: 200,
              body: [
                {
                  'user_id': sam,
                  'role': 'owner',
                  'joined_at': '2026-11-28T17:35:20.949258+00:00',
                  'person': {
                    'display_name': 'Sam',
                    'birth_month': 5,
                    'birth_day': 4,
                  },
                },
                {
                  'user_id': jordan,
                  'role': 'member',
                  'joined_at': '2026-11-29T09:00:00+00:00',
                  'person': {
                    'display_name': 'Jordan',
                    'birth_month': 2,
                    'birth_day': 29,
                  },
                },
              ],
            );
    });

    test(
      'reads the group and its active members, in the order they joined',
      () async {
        final group = await crew.group(usuals);

        expect(group.name, 'The Usuals');
        expect(group.ownerId, sam);
        expect(group.members.map((m) => m.firstName), ['Sam', 'Jordan']);
        expect(group.members.map((m) => m.joinOrder), [0, 1]);
        expect(group.members.first.role, CrewRole.owner);
        expect(group.members.last.role, CrewRole.member);
        expect(group.members.last.birthMonth, 2);
        expect(group.members.last.birthDay, 29);
        expect(group.members.last.joinedAt, DateTime.utc(2026, 11, 29, 9));
        expect(group.member(jordan)?.firstName, 'Jordan');
        expect(group.others(sam).map((m) => m.id), [jordan]);
        expect(group.photoPath, isNull);
      },
    );

    test('a member whose profile has no birthday yet reads as none, '
        'made on the website (Sprint 18)', () async {
      server.answer = (request) => request.target == 'groups'
          ? (
              status: 200,
              body: {'id': usuals, 'name': 'The Usuals', 'owner_id': sam},
            )
          : (
              status: 200,
              body: [
                {
                  'user_id': sam,
                  'role': 'owner',
                  'joined_at': '2026-11-28T17:35:20.949258+00:00',
                  'person': {
                    'display_name': 'Sam',
                    'birth_month': null,
                    'birth_day': null,
                  },
                },
              ],
            );
      final group = await crew.group(usuals);
      expect(group.members.single.firstName, 'Sam');
      expect(group.members.single.hasBirthday, isFalse);
    });

    test('reads the group photo\'s path (Sprint 8)', () async {
      final answer = server.answer;
      server.answer = (request) => request.target == 'groups'
          ? (
              status: 200,
              body: {
                'id': usuals,
                'name': 'The Usuals',
                'owner_id': sam,
                'photo_url': '$usuals/one.jpg',
              },
            )
          : answer(request);

      final group = await crew.group(usuals);

      expect(group.photoPath, '$usuals/one.jpg');
    });

    test('names every column it reads, and never birth_year', () async {
      await crew.group(usuals);

      final groups = server.seen.firstWhere((r) => r.target == 'groups');
      expect(groups.query['select'], 'id,name,owner_id,photo_url');
      expect(groups.query['id'], 'eq.$usuals');

      final members = server.seen.firstWhere((r) => r.target == 'memberships');
      final columns = members.query['select']!;
      expect(columns, contains('profiles(display_name,birth_month,birth_day)'));
      expect(columns, isNot(contains('*')));
      expect(columns, isNot(contains('birth_year')));
      expect(members.query['group_id'], 'eq.$usuals');
      expect(members.query['left_at'], 'is.null');
      expect(members.query['order'], startsWith('joined_at.asc'));
    });

    test('a group the caller can\'t see is notAMember', () async {
      // Row-level security hides the row, so .single() finds none.
      server.answer = (_) => postgrestError('PGRST116', status: 406);
      await expectLater(crew.group(usuals), failsWith(CrewProblem.notAMember));
    });

    test('no connection is the server not reached', () async {
      await server.goOffline();
      await expectLater(crew.group(usuals), failsWith(CrewProblem.unreachable));
    });
  });

  group('startGroup', () {
    test('calls start_group with the name and returns the id', () async {
      server.answer = (_) => (status: 200, body: usuals);
      expect(await crew.startGroup('The Usuals'), usuals);

      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.target, 'rpc/start_group');
      expect(request.body, {'group_name': 'The Usuals'});
    });

    for (final (code, problem) in [
      ('RD002', CrewProblem.noProfile),
      ('RD003', CrewProblem.alreadyInGroup),
      ('23514', CrewProblem.nameRefused),
      ('RD001', CrewProblem.unreachable),
    ]) {
      test('$code is ${problem.name}', () async {
        server.answer = (_) => postgrestError(code);
        await expectLater(crew.startGroup('The Usuals'), failsWith(problem));
      });
    }
  });

  group('joinGroup', () {
    test(
      'calls join_group with the code as typed and returns the id',
      () async {
        server.answer = (_) => (status: 200, body: usuals);
        expect(await crew.joinGroup('k7q 2xm'), usuals);

        final request = server.seen.single;
        expect(request.target, 'rpc/join_group');
        expect(request.body, {'invite_code': 'k7q 2xm'});
      },
    );

    test('a code no invite has answers null, which is codeNotFound', () async {
      // `join_group` returns null for it, so the miss it records stays.
      server.answer = (_) => (status: 200, body: null);
      await expectLater(
        crew.joinGroup('K7Q2XN'),
        failsWith(CrewProblem.codeNotFound),
      );
    });

    for (final (code, problem) in [
      ('RD004', CrewProblem.codeNotFound),
      ('RD005', CrewProblem.codeExpired),
      ('RD014', CrewProblem.tooManyCodeTries),
      ('RD003', CrewProblem.alreadyInGroup),
      ('RD002', CrewProblem.noProfile),
      ('42501', CrewProblem.unreachable),
    ]) {
      test('$code is ${problem.name}, read from the code alone', () async {
        server.answer = (_) =>
            postgrestError(code, message: 'invite_code_not_found');
        await expectLater(crew.joinGroup('K7Q2XM'), failsWith(problem));
      });
    }

    test('no connection is the server not reached', () async {
      await server.goOffline();
      await expectLater(
        crew.joinGroup('K7Q2XM'),
        failsWith(CrewProblem.unreachable),
      );
    });
  });

  group('invite', () {
    test('calls group_invite and reads the code and when it ends', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'code': 'QN5JZ2', 'expires_at': '2026-12-05T17:35:37.881473+00:00'},
        ],
      );
      final invite = await crew.invite(usuals);

      expect(
        invite,
        GroupInvite(
          code: 'QN5JZ2',
          expiresAt: DateTime.parse('2026-12-05T17:35:37.881473Z'),
        ),
      );
      final request = server.seen.single;
      expect(request.target, 'rpc/group_invite');
      expect(request.body, {'group_id': usuals});
    });

    test('RD006 is notAMember', () async {
      server.answer = (_) => postgrestError('RD006');
      await expectLater(crew.invite(usuals), failsWith(CrewProblem.notAMember));
    });
  });

  // Sprint 8: the owner's and members' calls, each by its server function
  // and arguments, and the three new codes the screens tell apart.
  group('Sprint 8 calls', () {
    final calls = <String, (Future<Object?> Function(), Map<String, Object?>)>{
      'replace_group_invite': (
        () => crew.replaceInvite(usuals),
        {'group_id': usuals},
      ),
      'rename_group': (
        () => crew.renameGroup(usuals, 'The Regulars'),
        {'group_id': usuals, 'new_name': 'The Regulars'},
      ),
      'set_group_photo': (
        () => crew.setGroupPhoto(usuals, '$usuals/one.jpg'),
        {'group_id': usuals, 'photo_path': '$usuals/one.jpg'},
      ),
      'remove_member': (
        () => crew.removeMember(usuals, jordan),
        {'group_id': usuals, 'member_id': jordan},
      ),
      'leave_group': (() => crew.leaveGroup(usuals), {'group_id': usuals}),
      'transfer_ownership': (
        () => crew.transferOwnership(usuals, jordan),
        {'group_id': usuals, 'new_owner_id': jordan},
      ),
    };

    for (final MapEntry(key: name, value: (call, params)) in calls.entries) {
      test('calls $name with its arguments', () async {
        server.answer = (_) => name == 'replace_group_invite'
            ? (
                status: 200,
                body: [
                  {'code': 'P3R8TN', 'expires_at': '2026-12-08T18:00:00+00:00'},
                ],
              )
            : (status: 200, body: null);

        await call();

        final request = server.seen.single;
        expect(request.target, 'rpc/$name');
        expect(request.body, params);
      });
    }

    test('replace_group_invite gives the fresh code', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'code': 'P3R8TN', 'expires_at': '2026-12-08T18:00:00+00:00'},
        ],
      );

      final invite = await crew.replaceInvite(usuals);

      expect(invite.code, 'P3R8TN');
      expect(invite.expiresAt, DateTime.utc(2026, 12, 8, 18));
    });

    test('clearing the photo sends a null path', () async {
      server.answer = (_) => (status: 200, body: null);

      await crew.setGroupPhoto(usuals, null);

      expect(server.seen.single.body, {'group_id': usuals, 'photo_path': null});
    });

    for (final (code, problem) in [
      ('RD021', CrewProblem.notTheOwner),
      ('RD022', CrewProblem.ownerMustTransfer),
      ('RD023', CrewProblem.memberGone),
      ('RD006', CrewProblem.notAMember),
      ('23514', CrewProblem.nameRefused),
      ('RD024', CrewProblem.unreachable),
    ]) {
      test('$code is ${problem.name}, read from the code alone', () async {
        server.answer = (_) => postgrestError(code);
        await expectLater(
          crew.removeMember(usuals, jordan),
          failsWith(problem),
        );
      });
    }
  });
}
