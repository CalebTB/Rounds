// A brand-new account made by an emailed code, signed in for real through
// Supabase Auth on the LOCAL stack, read over the REST API as the app
// reads it (Sprint 4, the audit's gap X1). `supabase/tests/new_account_test.sql`
// checks the same account made in SQL with a hand-written token; this one
// has the token Supabase Auth really issues, and PostgREST really checks.
//
// The story:
//   1. Sam, Jordan, Riley and Casey are in The Usuals (made as the other
//      flows make it, and kept if it's there), with this run's swap: an
//      RSVP, Secret Santa on, all four in, a pair, a wish list and the
//      draw. So every table has a row to leak, and Sam reads each.
//   2. A new address signs up by code. Before it has a profile it reads
//      nothing from any table (app_config aside, which anyone may read):
//      no group, no members, no invites, no events, no RSVPs, no Secret
//      Santa rows. Nor can it read the swap by id, or Sam's invite code.
//   3. It makes a profile, as Your profile does, and then reads its own
//      profile alone, and still no group or events.
//
// Run it with the local stack up (supabase start):
//   flutter test --tags local_stack --run-skipped test/local_stack/new_account_local_stack_test.dart
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
//
// Each run sends one email and makes a swap of its own, drawn, which stays
// behind until `supabase db reset`.
@Tags(['local_stack'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/email_code_auth.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/ids/random_uuid.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/crew/supabase_crew_repository.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/events/supabase_events_repository.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:rounds/features/profile/supabase_profile_repository.dart';
import 'package:rounds/features/santa/data/santa_failure.dart';
import 'package:rounds/features/santa/data/supabase_santa_repository.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';
import 'package:rounds/features/santa/models/santa_pair.dart';
import 'package:rounds/features/santa/models/wish_list.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/fake_clock.dart';
import '../support/fake_time_zone.dart';
import 'local_stack.dart';
import 'mailpit.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final riley = testPeople[3];
final casey = testPeople[4];

/// Every table in public, as `docs/names.json` lists those made so far,
/// with the columns a signed-in person may ask for: `profiles.birth_year`
/// is nobody's to read, so `profiles` names its columns.
const tables = {
  'profiles': 'id, display_name, birth_month, birth_day, created_at',
  'groups': '*',
  'memberships': '*',
  'group_invites': '*',
  'invite_code_attempts': '*',
  'events': '*',
  'rsvps': '*',
  'secret_santa': '*',
  'ss_participants': '*',
  'ss_exclusions': '*',
  'ss_assignments': '*',
  'ss_wishes': '*',
};

/// Nobody may read it at all, through the API: every privilege revoked.
const refusedWhole = {'invite_code_attempts'};

/// Postgres's insufficient_privilege.
const permissionDenied = '42501';

void main() {
  late LocalStack stack;
  late Mailpit mailpit;
  late LocalPerson asSam;
  late String usuals;
  late String inviteCode;
  final swapId = randomUuid();

  late SupabaseClient newcomer;
  late String newcomerId;

  /// What [client] reads of [table]: its rows, or the refusal's code.
  Future<Object> read(SupabaseClient client, String table) async {
    try {
      return await client.from(table).select(tables[table]!);
    } on PostgrestException catch (error) {
      return error.code ?? 'no code';
    }
  }

  setUpAll(() async {
    stack = await LocalStack.find();
    mailpit = Mailpit(stack.mailpitUrl);

    // 1. The Usuals and this run's drawn swap.
    asSam = await stack.signInAs(sam);
    final others = [
      for (final person in [jordan, riley, casey]) await stack.signInAs(person),
    ];
    for (final (n, who) in [asSam, ...others].indexed) {
      if (!await who.profiles.hasProfile(who.id)) {
        await who.profiles.saveProfile(
          who.id,
          ProfileDraft(
            firstName: who.person.firstName,
            birthMonth: 3 + n,
            birthDay: 10 + n,
          ),
        );
      }
    }
    try {
      usuals = await asSam.crew.startGroup('The Usuals');
    } on CrewFailure catch (failure) {
      expect(failure.problem, CrewProblem.alreadyInGroup);
      usuals = (await asSam.crew.myGroupId(sam.id))!;
    }
    inviteCode = (await asSam.crew.invite(usuals)).code;
    for (final who in others) {
      expect(await who.crew.joinGroup(inviteCode), usuals);
    }
    await asSam.events.create(
      usuals,
      EventDraft(
        title: 'New-account swap',
        day: const CalendarDay(2026, 12, 19),
        secretSanta: true,
      ),
      zone: FakeTimeZone.central,
      eventId: swapId,
    );
    await asSam.events.answer(
      swapId,
      personId: sam.id,
      response: RsvpResponse.going,
    );
    for (final who in [asSam, ...others]) {
      await who.santa.answer(
        swapId,
        personId: who.id,
        answer: SantaAnswer.joined,
      );
    }
    await asSam.santa.saveWish(
      swapId,
      personId: sam.id,
      wish: const WishList(note: 'Tea, please.'),
    );
    await asSam.santa.addPair(swapId, SantaPair(sam.id, jordan.id));
    await asSam.santa.draw(swapId);

    // 2. A new address, signed up and in by its emailed code.
    final address = 'new-${randomUuid()}@example.test';
    newcomer = stack.emailClient();
    final auth = EmailCodeAuth(newcomer.auth, clock: FakeClock(testToday));
    addTearDown(auth.dispose);
    await auth.sendCode(address);
    await auth.verifyCode(address, await mailpit.codeFor(address));
    newcomerId = newcomer.auth.currentUser!.id;
  });
  tearDownAll(() async {
    mailpit.close();
    await stack.close();
  });

  test('Sam, in the group with the drawn swap, reads a row of every table '
      'but invite_code_attempts, so there is something to leak', () async {
    for (final table in tables.keys) {
      final rows = await read(asSam.client, table);
      if (refusedWhole.contains(table)) {
        expect(rows, permissionDenied, reason: table);
      } else {
        expect(
          rows,
          isA<List>().having((r) => r, 'rows', isNotEmpty),
          reason: table,
        );
      }
    }
  });

  test('the new account is signed in by Supabase Auth itself, with no '
      'profile', () async {
    final session = newcomer.auth.currentSession!;
    expect(session.user.id, newcomerId);
    expect(testPeople.map((p) => p.id), isNot(contains(newcomerId)));
    final profiles = SupabaseProfileRepository(newcomer);
    expect(await profiles.hasProfile(newcomerId), isFalse);
  });

  test('with no profile it reads nothing from any table: no group, no '
      'events, no Secret Santa rows', () async {
    for (final table in tables.keys) {
      final rows = await read(newcomer, table);
      if (refusedWhole.contains(table)) {
        expect(rows, permissionDenied, reason: table);
      } else {
        expect(rows, isEmpty, reason: table);
      }
    }
    // app_config is everyone's, signed out too.
    expect(await newcomer.from('app_config').select('key'), isNotEmpty);
  });

  test("through the app's repositories it is in no group, and can't read "
      "the swap or the group's invite", () async {
    final crew = SupabaseCrewRepository(newcomer);
    expect(await crew.myGroupId(newcomerId), isNull);
    await expectLater(
      crew.invite(usuals),
      throwsA(isA<CrewFailure>()),
      reason: "only a member reads the group's code",
    );
    final santa = SupabaseSantaRepository(newcomer);
    await expectLater(
      santa.load(swapId, personId: newcomerId),
      throwsA(
        isA<SantaFailure>().having(
          (f) => f.problem,
          'problem',
          SantaProblem.notFound,
        ),
      ),
    );
    await expectLater(
      santa.draw(swapId),
      throwsA(
        isA<SantaFailure>().having(
          (f) => f.problem,
          'problem',
          SantaProblem.notFound,
        ),
      ),
    );
    final events = SupabaseEventsRepository(newcomer);
    expect(await events.hasAnyEvent(usuals), isFalse);
  });

  test('it makes a profile, and then reads its own profile alone, and still '
      'no group or events', () async {
    final profiles = SupabaseProfileRepository(newcomer);
    await profiles.saveProfile(
      newcomerId,
      ProfileDraft(firstName: 'Quinn', birthMonth: 5, birthDay: 6),
    );
    expect(await profiles.hasProfile(newcomerId), isTrue);

    final seen = await newcomer.from('profiles').select('id, display_name');
    expect(seen, [
      {'id': newcomerId, 'display_name': 'Quinn'},
    ]);
    for (final table in tables.keys.where((t) => t != 'profiles')) {
      final rows = await read(newcomer, table);
      if (refusedWhole.contains(table)) {
        expect(rows, permissionDenied, reason: table);
      } else {
        expect(rows, isEmpty, reason: table);
      }
    }
  });
}
