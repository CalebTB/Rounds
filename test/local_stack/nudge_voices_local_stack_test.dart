// plus-2's "Done when" lines that need the real server, through the app's
// real repositories (SupabaseNudgeVoiceRepository, SupabaseNudgeRepository,
// SupabaseInboxRepository, SupabaseAppIconRepository) on the real
// SupabaseClient, against the LOCAL stack, as the test people. The fakes'
// tests prove the screens (test/features/nudge_voice, app_icon); the
// database's own rules are supabase/tests/nudge_voice_test.sql. This proves
// the same lines through the code the app runs:
//
//   "A free group doesn't see them": the server says Standard, refuses a
//   pick, and says the group has no Rounds+, which keeps the icons away.
//   "A lapse returns nudges to today's voice and the icon to the standard
//   one": the next nudge is Standard, and the answer the icon goes back on
//   is no. A nudge already sent keeps its words.
//
// Run it with the local stack up (supabase start):
//   flutter test --tags local_stack --run-skipped test/local_stack/nudge_voices_local_stack_test.dart
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
//
// The test pass's switch is off from its migration, so it is turned on in
// the local database with `supabase db query`, which is local unless told
// otherwise. It leaves the local data as the other local-stack files
// expect it: Sam owns The Usuals with Jordan in it, and Alex is in no
// group. It leaves three events, a voice and a Rounds+ that ended.
@Tags(['local_stack'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock.dart';
import 'package:rounds/core/ids/random_uuid.dart';
import 'package:rounds/features/app_icon/supabase_app_icon_repository.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/supabase_inbox_repository.dart';
import 'package:rounds/features/nudge/nudge_kind.dart';
import 'package:rounds/features/nudge/supabase_nudge_repository.dart';
import 'package:rounds/features/nudge_voice/nudge_voice.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_repository.dart';
import 'package:rounds/features/nudge_voice/supabase_nudge_voice_repository.dart';
import 'package:rounds/features/profile/profile_draft.dart';

import '../support/fake_time_zone.dart';
import 'local_stack.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];

final refused = throwsA(
  isA<NudgeVoiceFailure>().having(
    (failure) => failure.kind,
    'kind',
    NudgeVoiceFailureKind.notYours,
  ),
);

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
  late LocalPerson asJordan;
  late LocalPerson asAlex;
  late String groupId;

  SupabaseNudgeVoiceRepository voicesOf(LocalPerson who) =>
      SupabaseNudgeVoiceRepository(who.client);

  Future<bool> opensIcons(LocalPerson who) async =>
      (await SupabaseAppIconRepository(
        who.client,
      ).groupsWithPlus([groupId])).contains(groupId);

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

  /// Jordan's bell row for [eventId]'s nudge.
  Future<InboxItem> inJordansBell(String eventId) async =>
      (await SupabaseInboxRepository(asJordan.client).recent()).singleWhere(
        (item) =>
            item.eventId == eventId && item.kind.serverName == 'rsvp_nudge',
      );

  /// Sam makes an event and nudges Jordan, who hasn't answered it.
  Future<String> nudgeJordan() async {
    final eventId = randomUuid();
    await asSam.events.create(
      groupId,
      EventDraft(title: 'Game night', day: const CalendarDay(2030, 6, 15)),
      zone: FakeTimeZone.central,
      eventId: eventId,
    );
    await SupabaseNudgeRepository(
      asSam.client,
      const SystemClock(),
    ).send(eventId, jordan.id, NudgeKind.rsvp);
    return eventId;
  }

  setUpAll(() async {
    stack = await LocalStack.find();
    asSam = await stack.signInAs(sam);
    asJordan = await stack.signInAs(jordan);
    asAlex = await stack.signInAs(alex);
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

  test('without Rounds+ the voice is Standard, the owner is refused, and '
      'no icon opens', () async {
    await roundsPlus('off');
    expect(await voicesOf(asSam).voice(groupId), NudgeVoice.standard);
    await expectLater(
      voicesOf(asSam).setVoice(groupId, NudgeVoice.playful),
      refused,
    );
    expect(await opensIcons(asSam), isFalse);
    final nudged = await nudgeJordan();
    expect((await inJordansBell(nudged)).voiced, isNull);
  });

  test('with Rounds+ only the owner picks, and everyone in the group reads '
      'it and has the icons', () async {
    await roundsPlus('active');
    for (final voice in [
      NudgeVoice.dry,
      NudgeVoice.standard,
      NudgeVoice.playful,
    ]) {
      await voicesOf(asSam).setVoice(groupId, voice);
      expect(await voicesOf(asJordan).voice(groupId), voice);
    }
    for (final other in [asJordan, asAlex]) {
      await expectLater(
        voicesOf(other).setVoice(groupId, NudgeVoice.dry),
        refused,
      );
    }
    await expectLater(voicesOf(asAlex).voice(groupId), refused);
    expect(await voicesOf(asSam).voice(groupId), NudgeVoice.playful);
    expect(await opensIcons(asSam), isTrue);
    expect(await opensIcons(asJordan), isTrue);
  });

  test('a nudge keeps the voice it was sent in, through another pick and '
      'the end of Rounds+; the next one after that is Standard', () async {
    await roundsPlus('active');
    await voicesOf(asSam).setVoice(groupId, NudgeVoice.playful);
    final before = await nudgeJordan();
    expect((await inJordansBell(before)).voiced?.voice, NudgeVoice.playful);

    await voicesOf(asSam).setVoice(groupId, NudgeVoice.dry);
    await roundsPlus('lapsed');
    expect(await voicesOf(asSam).voice(groupId), NudgeVoice.standard);
    await expectLater(
      voicesOf(asSam).setVoice(groupId, NudgeVoice.playful),
      refused,
    );
    expect(await opensIcons(asJordan), isFalse);
    final after = await nudgeJordan();
    expect((await inJordansBell(after)).voiced, isNull);
    expect((await inJordansBell(before)).voiced?.voice, NudgeVoice.playful);

    // The pick was kept, and counts again once Rounds+ is back.
    await roundsPlus('active');
    expect(await voicesOf(asJordan).voice(groupId), NudgeVoice.dry);
    await roundsPlus('lapsed');
  });
}
