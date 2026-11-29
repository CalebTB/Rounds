// Sprint 1's crew flow through the app's real repositories, on the real
// SupabaseClient, against the LOCAL Supabase stack. The other repository
// tests talk to a stand-in for PostgREST; this proves the request shapes
// against the real one, with its real access rules.
//
// Done when, in part:
//   1. "One test person starts a group. A second ... joins with the typed
//      code and shows in the first one's Crew list after a pull down." A
//      pull down makes the same crew read as the first load.
//   3. "An expired or mistyped code says so plainly." The mistyped half.
//      A code only expires after 7 days, or by a write past row-level
//      security, which supabase/tests/join_group_test.sql makes inside
//      its own transaction. This test makes no such write.
//   4. "Tests prove a test person outside the group can read nothing from
//      the four tables." Through PostgREST, as Alex and signed out.
//
// Run it with the local stack up (supabase start):
//   flutter test --tags local_stack --run-skipped
// or, the same, through the preset in dart_test.yaml:
//   flutter test -P local_stack
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
//
// It signs in through the stand-in sign-in as the seed's test people, with
// the local-only password, and reads the address and publishable key from
// `supabase status` (test/local_stack/local_stack.dart). No key that
// bypasses row-level security, and nothing to clean up.
//
// It passes again without a reset: profiles are saved over, Sam keeps the
// group he started, and Jordan joining the group he is in just gets it
// back (decision 9). Since Sprint 4 it does so only twice an hour: Alex's
// four wrong codes a run count towards join_group's 10 misses an hour
// (RD014), so a third run within the hour needs a reset. Hand testing on the local stack can break what it
// needs: Sam in no group or in one he owns, Jordan in no group or in Sam's,
// and Alex in no group. `supabase db reset` puts that back.
//
// It leaves its rows behind, and `supabase test db` expects a freshly
// reset database: its files make the same profiles and fail on these.
// So run them in this order:
//   supabase db reset && supabase test db
//   flutter test --tags local_stack --run-skipped
@Tags(['local_stack'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/crew/group_invite.dart';
import 'package:rounds/features/crew/supabase_crew_repository.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'local_stack.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];

/// Six characters from letters and digits that can't be misread: no 0, O,
/// 1, I or L (decision 4).
final inviteCode = RegExp(r'^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{6}$');

/// Postgres's "permission denied", which PostgREST passes on as the code.
const permissionDenied = '42501';

Matcher failsWith(CrewProblem problem) =>
    throwsA(isA<CrewFailure>().having((f) => f.problem, 'problem', problem));

Matcher refusedWith(String code) =>
    throwsA(isA<PostgrestException>().having((e) => e.code, 'code', code));

/// The code as a friend might type it from a message: lower case, split in
/// two, with spaces around it.
String typedLoosely(String code) =>
    '  ${code.substring(0, 3).toLowerCase()} '
    '${code.substring(3).toLowerCase()} ';

/// Codes a friend could mistype, none of which can be a real code: one
/// character short, one too many, and the letter O, which no code has.
List<String> mistypesOf(String code) => [
  code.substring(0, 5),
  code.substring(0, 5).toLowerCase(),
  '${code}2',
  'O${code.substring(1)}',
];

void main() {
  late LocalStack stack;
  late LocalPerson asSam;
  late LocalPerson asJordan;
  late LocalPerson asAlex;

  setUpAll(() async {
    stack = await LocalStack.find();
    asSam = await stack.signInAs(sam);
    asJordan = await stack.signInAs(jordan);
    asAlex = await stack.signInAs(alex);
  });
  tearDownAll(() => stack.close());

  // Each step runs once, from whichever test needs it first, so any one
  // test can also run alone (--plain-name).

  Future<({String groupId, GroupInvite invite})>? samsGroupOnce;

  /// Sam saves his profile, starts The Usuals or finds the group he is
  /// already in, and opens Invite to group.
  Future<({String groupId, GroupInvite invite})> samsGroup() =>
      samsGroupOnce ??=
          () async {
            await asSam.profiles.saveProfile(
              sam.id,
              ProfileDraft(
                firstName: 'Sam',
                birthMonth: 3,
                birthDay: 14,
                birthYear: 1994,
              ),
            );
            expect(await asSam.profiles.hasProfile(sam.id), isTrue);

            String groupId;
            try {
              groupId = await asSam.crew.startGroup('The Usuals');
            } on CrewFailure catch (failure) {
              expect(
                failure.problem,
                CrewProblem.alreadyInGroup,
                reason: 'a second run finds Sam in the group he started',
              );
              final mine = await asSam.crew.myGroupId(sam.id);
              expect(mine, isNotNull);
              groupId = mine!;
            }
            expect(await asSam.crew.myGroupId(sam.id), groupId);

            final asked = DateTime.now();
            final invite = await asSam.crew.invite(groupId);
            return (groupId: groupId, invite: invite, asked: asked);
          }().then((made) {
            // The server's clock, which a test can't move: the bounds allow
            // for the moment between asking and the answer.
            expect(made.invite.code, matches(inviteCode));
            expect(made.invite.expiresAt.isAfter(made.asked), isTrue);
            expect(
              made.invite.expiresAt.isBefore(
                made.asked.add(const Duration(days: 7, minutes: 2)),
              ),
              isTrue,
              reason: 'a code lasts 7 days: ${made.invite.expiresAt}',
            );
            return (groupId: made.groupId, invite: made.invite);
          });

  Future<void>? jordanInOnce;

  /// Jordan saves his profile, changes his birthday, and joins with Sam's
  /// code as he might type it.
  Future<void> jordanIn() => jordanInOnce ??= () async {
    final (:groupId, :invite) = await samsGroup();
    await asJordan.profiles.saveProfile(
      jordan.id,
      ProfileDraft(
        firstName: 'Jordan',
        birthMonth: 7,
        birthDay: 1,
        birthYear: 1995,
      ),
    );
    // A second save, as when he goes back from Join and Continues again:
    // the row is there, so it is updated.
    await asJordan.profiles.saveProfile(
      jordan.id,
      ProfileDraft(
        firstName: 'Jordan',
        birthMonth: 7,
        birthDay: 2,
        birthYear: 1995,
      ),
    );
    expect(await asJordan.crew.joinGroup(typedLoosely(invite.code)), groupId);
  }();

  Future<void>? alexOutsideOnce;

  /// Alex saves his profile and stays in no group.
  Future<void> alexOutside() => alexOutsideOnce ??= () async {
    await asAlex.profiles.saveProfile(
      alex.id,
      ProfileDraft(firstName: 'Alex', birthMonth: 11, birthDay: 30),
    );
    expect(await asAlex.profiles.hasProfile(alex.id), isTrue);
    expect(
      await asAlex.crew.myGroupId(alex.id),
      isNull,
      reason: 'Alex must be in no group. Run supabase db reset.',
    );
  }();

  group('one person starts a group, a second joins with the typed code', () {
    test('Sam saves his profile, starts The Usuals or keeps his, and gets '
        'its invite; asking again gives the same code', () async {
      final (:groupId, :invite) = await samsGroup();
      final group = await asSam.crew.group(groupId);
      expect(group.ownerId, sam.id);
      expect(group.member(sam.id)?.role, CrewRole.owner);
      expect(await asSam.crew.invite(groupId), invite);
    });

    test('Jordan saves his profile and joins with the code in lower case '
        'with spaces; joining again gives the same group back', () async {
      final (:groupId, :invite) = await samsGroup();
      await jordanIn();
      expect(await asJordan.crew.myGroupId(jordan.id), groupId);
      expect(await asJordan.crew.joinGroup(invite.code), groupId);
      expect(await asJordan.crew.myGroupId(jordan.id), groupId);
    });

    test('Sam\'s crew read, as a pull down makes it, has Jordan with his '
        'first name and his saved birthday', () async {
      final (:groupId, invite: _) = await samsGroup();
      await jordanIn();
      final group = await asSam.crew.group(groupId);
      final jordansRow = group.member(jordan.id);
      expect(jordansRow, isNotNull, reason: '$group');
      expect(jordansRow!.firstName, 'Jordan');
      expect(jordansRow.birthMonth, 7);
      expect(jordansRow.birthDay, 2, reason: 'the second save updated it');
      expect(jordansRow.role, CrewRole.member);
      final samsRow = group.member(sam.id)!;
      expect(samsRow.joinOrder, lessThan(jordansRow.joinOrder));
    });

    test(
      'Jordan reads the same group, with Sam, and the same invite',
      () async {
        final (:groupId, :invite) = await samsGroup();
        await jordanIn();
        final group = await asJordan.crew.group(groupId);
        final samsRow = group.member(sam.id);
        expect(samsRow, isNotNull, reason: '$group');
        expect(samsRow!.firstName, 'Sam');
        expect((samsRow.birthMonth, samsRow.birthDay), (3, 14));
        expect(await asJordan.crew.invite(groupId), invite);
      },
    );

    test('nobody reads birth_year, its owner included, so select * is '
        'refused', () async {
      await jordanIn();
      Future<Object?> yearOf(LocalPerson reader, String id) =>
          reader.client.from('profiles').select('birth_year').eq('id', id);
      await expectLater(
        yearOf(asSam, jordan.id),
        refusedWith(permissionDenied),
      );
      await expectLater(
        yearOf(asJordan, jordan.id),
        refusedWith(permissionDenied),
      );
      await expectLater(
        asSam.client.from('profiles').select().eq('id', jordan.id),
        refusedWith(permissionDenied),
      );
    });
  });

  group('a mistyped code', () {
    test('comes back as the mistyped failure, and joins nothing', () async {
      final (groupId: _, :invite) = await samsGroup();
      await alexOutside();
      for (final mistyped in mistypesOf(invite.code)) {
        await expectLater(
          asAlex.crew.joinGroup(mistyped),
          failsWith(CrewProblem.codeNotFound),
          reason: mistyped,
        );
      }
      expect(await asAlex.crew.myGroupId(alex.id), isNull);
    });
  });

  group('outside the group: Alex, with a profile and no group', () {
    test('reads nothing from groups, memberships and group_invites, and '
        'only himself from profiles', () async {
      await samsGroup();
      await jordanIn();
      await alexOutside();
      final db = asAlex.client;
      expect(await db.from('groups').select('id, name, owner_id'), isEmpty);
      expect(await db.from('memberships').select('group_id, user_id'), isEmpty);
      expect(await db.from('group_invites').select('id, code'), isEmpty);
      final people = await db.from('profiles').select('id, display_name');
      expect([for (final row in people) row['id']], [alex.id]);
    });

    test('asking for Sam\'s group by its id finds nothing either', () async {
      final (:groupId, invite: _) = await samsGroup();
      await jordanIn();
      await alexOutside();
      final db = asAlex.client;
      expect(await db.from('groups').select('id').eq('id', groupId), isEmpty);
      expect(
        await db.from('memberships').select('user_id').eq('group_id', groupId),
        isEmpty,
      );
      expect(
        await db.from('group_invites').select('code').eq('group_id', groupId),
        isEmpty,
      );
      expect(
        await db.from('profiles').select('id').inFilter('id', [
          sam.id,
          jordan.id,
        ]),
        isEmpty,
      );
    });

    test('through the repositories: no group, Sam\'s group and its invite '
        'refused, and no sign of Sam\'s profile', () async {
      final (:groupId, invite: _) = await samsGroup();
      await alexOutside();
      expect(await asAlex.crew.myGroupId(alex.id), isNull);
      expect(await asAlex.crew.myGroupId(sam.id), isNull);
      await expectLater(
        asAlex.crew.group(groupId),
        failsWith(CrewProblem.notAMember),
      );
      await expectLater(
        asAlex.crew.invite(groupId),
        failsWith(CrewProblem.notAMember),
      );
      expect(await asAlex.profiles.hasProfile(sam.id), isFalse);
    });
  });

  group('signed out', () {
    test('every one of the four tables is refused', () async {
      await samsGroup();
      final db = stack.signedOut();
      const reads = {
        'profiles': 'id, display_name',
        'groups': 'id, name',
        'memberships': 'group_id, user_id',
        'group_invites': 'group_id, code',
      };
      for (final MapEntry(key: table, value: columns) in reads.entries) {
        await expectLater(
          db.from(table).select(columns),
          refusedWith(permissionDenied),
          reason: table,
        );
      }
    });

    test('the three server functions are refused', () async {
      final (:groupId, :invite) = await samsGroup();
      final db = stack.signedOut();
      final calls = {
        'start_group': {'group_name': 'The Usuals'},
        'join_group': {'invite_code': invite.code},
        'group_invite': {'group_id': groupId},
      };
      for (final MapEntry(key: name, value: params) in calls.entries) {
        await expectLater(
          db.rpc<Object?>(name, params: params),
          refusedWith(permissionDenied),
          reason: name,
        );
      }
      await expectLater(
        SupabaseCrewRepository(db).joinGroup(invite.code),
        failsWith(CrewProblem.unreachable),
      );
    });
  });
}
