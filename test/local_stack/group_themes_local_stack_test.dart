// themes-1's "Done when" lines that need the real server, through the
// app's real repository (SupabaseGroupThemeRepository) on the real
// SupabaseClient and Supabase Realtime, against the LOCAL stack, as the
// test people. The fakes' tests prove the screens
// (test/features/group_theme); the database's own rules are
// supabase/tests/group_themes_test.sql. This proves the same lines through
// the code the app runs:
//
//   4. "A member's phone picks up a theme change within a few seconds,
//      without restarting": Jordan hears Sam's pick and reads it. Alex, in
//      no group, hears and reads nothing.
//   6. "A free group can't set a theme, by the server's rule": Sam is
//      refused before Rounds+ and once it has ended, and the pick is kept.
//
// Each listener hears once as it joins, so a test waits for that first,
// then counts what comes after the pick.
//
// Run it with the local stack up (supabase start; Realtime is on in
// supabase/config.toml):
//   flutter test --tags local_stack --run-skipped test/local_stack/group_themes_local_stack_test.dart
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
//
// The test pass's switch is off from its migration, so it is turned on in
// the local database with `supabase db query`, which is local unless told
// otherwise. It leaves the local data as the other local-stack files
// expect it: Sam owns The Usuals with Jordan in it, and Alex is in no
// group. It leaves a theme and a Rounds+ that ended.
@Tags(['local_stack'])
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/group_theme/supabase_group_theme_repository.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'local_stack.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];

/// "Within a few seconds", the Done when line's own words.
const aFewSeconds = Duration(seconds: 5);

/// How long someone is given to hear what they mustn't.
const quietFor = Duration(seconds: 5);

/// How long a listener is given to join.
const joinsWithin = Duration(seconds: 10);

/// How long a server that has just started is given to be heard at all.
const warmsWithin = Duration(seconds: 30);

Matcher refusedWith(String code) =>
    throwsA(isA<PostgrestException>().having((e) => e.code, 'code', code));

/// Runs [sql] in the local database, and nowhere else.
Future<void> setUpLocally(String sql) async {
  final run = await Process.run('supabase', ['db', 'query', sql]);
  if (run.exitCode != 0) {
    throw StateError('supabase db query failed.\n${run.stderr}');
  }
}

void main() {
  late LocalStack stack;
  late LocalPerson asSam;
  late SupabaseGroupThemeRepository sams;
  late SupabaseGroupThemeRepository jordans;
  late SupabaseGroupThemeRepository alexs;
  late String groupId;

  Future<void> withProfile(LocalPerson who, int month, int day) async {
    if (await who.profiles.hasProfile(who.id)) return;
    await who.profiles.saveProfile(
      who.id,
      ProfileDraft(
        firstName: who.person.firstName,
        birthMonth: month,
        birthDay: day,
      ),
    );
  }

  Future<void> roundsPlus(String state) => asSam.client.rpc<Object?>(
    'set_test_plus',
    params: {'group_id': groupId, 'state': state},
  );

  setUpAll(() async {
    stack = await LocalStack.find();
    asSam = await stack.signInAs(sam);
    final asJordan = await stack.signInAs(jordan);
    final asAlex = await stack.signInAs(alex);
    sams = SupabaseGroupThemeRepository(asSam.client);
    jordans = SupabaseGroupThemeRepository(asJordan.client);
    alexs = SupabaseGroupThemeRepository(asAlex.client);
    await withProfile(asSam, 3, 14);
    await withProfile(asJordan, 7, 2);
    await withProfile(asAlex, 11, 30);
    groupId =
        await asSam.crew.myGroupId(sam.id) ??
        await asSam.crew.startGroup('The Usuals');
    if (await asJordan.crew.myGroupId(jordan.id) == null) {
      final invite = await asSam.crew.invite(groupId);
      expect(await asJordan.crew.joinGroup(invite.code), groupId);
    }
    await setUpLocally(
      "update public.app_config set value = 'true' "
      "where key = 'plus_test_switch'",
    );
  });
  tearDownAll(() => stack.close());

  test('line 6: without Rounds+ the owner is refused, and nothing is '
      'picked', () async {
    await roundsPlus('off');
    final before = await jordans.read();
    await expectLater(
      sams.set(groupId, GroupTheme.ocean),
      refusedWith('RD105'),
    );
    expect(await jordans.read(), before);
  });

  test('line 4: a member hears each pick and reads it, within a few seconds; '
      'someone outside the group hears and reads nothing', () async {
    await roundsPlus('active');
    // Back to the app's own look, so the first pick below is a change.
    await sams.set(groupId, GroupTheme.original);

    var heard = 0;
    var alexHeard = 0;
    final jordanListens = jordans.changes().listen((_) => heard++);
    final alexListens = alexs.changes().listen((_) => alexHeard++);
    addTearDown(jordanListens.cancel);
    addTearDown(alexListens.cancel);
    Future<void> until(bool Function() done, Duration within) async {
      final clock = Stopwatch()..start();
      while (!done()) {
        if (clock.elapsed > within) fail('Not heard within $within.');
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }

    await until(() => heard > 0 && alexHeard > 0, joinsWithin);
    // Realtime says a listener has joined before it hears: a moment, or
    // several seconds for the first one since the server started. So picks
    // are made until one is heard, and only those after it are timed.
    final warmed = Stopwatch()..start();
    final joined = heard;
    for (var turn = 0; heard == joined; turn++) {
      if (warmed.elapsed > warmsWithin) fail('Nothing heard at all.');
      await sams.set(
        groupId,
        turn.isEven ? GroupTheme.ocean : GroupTheme.sunset,
      );
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    printOnFailure('Heard from ${warmed.elapsed} after joining.');
    final alexJoined = alexHeard;

    for (final theme in [GroupTheme.forest, GroupTheme.mono]) {
      final before = heard;
      await sams.set(groupId, theme);
      await until(() => heard > before, aFewSeconds);
      expect(await jordans.read(), {groupId: theme});
    }

    // The one on now again changes nothing, so nobody hears of it.
    final before = heard;
    await sams.set(groupId, GroupTheme.mono);
    await Future<void>.delayed(quietFor);
    expect(heard, before);
    expect(alexHeard, alexJoined);
    expect(await alexs.read(), isEmpty);
  });

  test('only the owner picks', () async {
    await expectLater(
      jordans.set(groupId, GroupTheme.sunset),
      refusedWith('RD021'),
    );
    await expectLater(
      alexs.set(groupId, GroupTheme.sunset),
      refusedWith('RD006'),
    );
    expect(await jordans.read(), {groupId: GroupTheme.mono});
  });

  test('line 6: once Rounds+ has ended the owner is refused again, and the '
      'pick is kept', () async {
    await roundsPlus('lapsed');
    await expectLater(
      sams.set(groupId, GroupTheme.ocean),
      refusedWith('RD105'),
    );
    expect(await jordans.read(), {groupId: GroupTheme.mono});
  });
}
