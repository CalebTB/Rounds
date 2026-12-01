// Sprint 8's "Done when" lines that need the real server, through the app's
// real repositories on the real SupabaseClient, against the LOCAL Supabase
// stack, as the test people. The fakes' tests prove the screens
// (test/features/crew/crew_done_when_test.dart); the database's own rules
// are supabase/tests/crew_manage_test.sql, blocks_reports_test.sql,
// group_photos_test.sql and crew_finish_access_test.sql. This proves the
// same lines through the code the app runs:
//
//   1. "An owner can't leave until ownership is transferred, and is a member
//      afterwards." Sam's leave is refused; he transfers to Jordan, reads
//      the group as a member, leaves, and is let back.
//   2. "A removed member loses the group's events at once on their own phone,
//      and can rejoin with a new code." Taylor's reads of the group and its
//      events are refused the moment Sam removes her (the next read, not a
//      delay: the live nudge to her phone is a step on a real phone), and a
//      code made after lets her back to the events.
//   3. "After Make a new code, the old code is refused." By Alex, who has
//      never been in the group, and by a person who was removed.
//   4. "Only the person who blocked can read that block, and the blocked
//      person can't tell." Jordan blocks Taylor; Taylor, Sam, Alex and a
//      signed-out caller read no block.
//   5. "A group photo set on one phone shows on another, everywhere the
//      letter tile did." Sam uploads, Jordan reads the path and the photo
//      through a signed link; Alex, outside the group, can't; Jordan can't
//      upload. Everywhere it shows is the fakes' test.
//   6. "A birth year is never sent to another phone." Nobody reads
//      birth_year through the profiles table, memberships or blocks, and the
//      group the app reads has none.
//
// Run it with the local stack up (supabase start) and a freshly reset
// database (supabase db reset: no profiles, no groups), before or instead
// of the other local-stack files, which assume a group Sam started and
// Taylor not yet in one:
//   flutter test --tags local_stack --run-skipped test/local_stack/crew_finish_local_stack_test.dart
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
//
// It puts everything back as it found it, so the next local-stack file
// can run: Sam owns The Usuals with Jordan and Taylor in it, nobody has a
// block or a photo, and Alex is in no group. A second run needs no reset,
// but a run that stopped halfway can leave Jordan the owner; then reset.
// It leaves a code or two and an event behind, which no other file minds.
@Tags(['local_stack'])
library;

import 'dart:io';
import 'dart:math' show Random;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/ids/id_maker.dart';
import 'package:rounds/core/ids/random_uuid.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/crew/supabase_group_photo_store.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/member/blocks_repository.dart';
import 'package:rounds/features/member/supabase_blocks_repository.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/fake_photos.dart';
import '../support/fake_time_zone.dart';
import 'local_stack.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final taylor = testPeople[6];

/// Postgres's "permission denied", which PostgREST passes on as the code.
const permissionDenied = '42501';

Matcher failsWith(CrewProblem problem) =>
    throwsA(isA<CrewFailure>().having((f) => f.problem, 'problem', problem));

Matcher refusedWith(String code) =>
    throwsA(isA<PostgrestException>().having((e) => e.code, 'code', code));

/// Ids that are the same on every run, so the run is the same too.
class SeededIds implements IdMaker {
  SeededIds(int seed) : _random = Random(seed);

  final Random _random;

  @override
  String newId() => randomUuid(_random);
}

void main() {
  late LocalStack stack;
  late LocalPerson asSam;
  late LocalPerson asJordan;
  late LocalPerson asAlex;
  late LocalPerson asTaylor;
  late String groupId;

  /// The blocks, as each person's client sees them.
  BlocksRepository blocksOf(LocalPerson person) =>
      SupabaseBlocksRepository(person.client);

  Future<void> saveProfile(LocalPerson person, int month, int day) =>
      person.profiles.saveProfile(
        person.id,
        ProfileDraft(
          firstName: person.person.firstName,
          birthMonth: month,
          birthDay: day,
          birthYear: 1990 + month,
        ),
      );

  /// The code that lets [person] in, made by [owner] (who is in the group).
  Future<void> bringIn(LocalPerson owner, LocalPerson person) async {
    final invite = await owner.crew.invite(groupId);
    expect(await person.crew.joinGroup(invite.code), groupId);
  }

  setUpAll(() async {
    stack = await LocalStack.find();
    asSam = await stack.signInAs(sam);
    asJordan = await stack.signInAs(jordan);
    asAlex = await stack.signInAs(alex);
    asTaylor = await stack.signInAs(taylor);
    await saveProfile(asSam, 3, 14);
    await saveProfile(asJordan, 7, 2);
    await saveProfile(asAlex, 11, 30);
    await saveProfile(asTaylor, 5, 9);

    // The Usuals: Sam, who owns it, with Jordan and Taylor in it.
    groupId = await asSam.crew.myGroupId(sam.id) ?? '';
    if (groupId.isEmpty) groupId = await asSam.crew.startGroup('The Usuals');
    for (final person in [asJordan, asTaylor]) {
      if (await person.crew.myGroupId(person.id) == null) {
        await bringIn(asSam, person);
      }
    }
    expect(await asAlex.crew.myGroupId(alex.id), isNull);
    expect((await asSam.crew.group(groupId)).ownerId, sam.id);
    expect((await asSam.crew.group(groupId)).members, hasLength(3));
  });
  tearDownAll(() => stack.close());

  test('line 1: an owner\'s leave is refused; after a transfer he is a '
      'member, can leave, and is let back', () async {
    await expectLater(
      asSam.crew.leaveGroup(groupId),
      failsWith(CrewProblem.ownerMustTransfer),
    );
    expect(await asSam.crew.myGroupId(sam.id), groupId);

    // Only the owner transfers, and only to someone in the group.
    await expectLater(
      asJordan.crew.transferOwnership(groupId, jordan.id),
      throwsA(isA<CrewFailure>()),
    );
    await expectLater(
      asSam.crew.transferOwnership(groupId, alex.id),
      throwsA(isA<CrewFailure>()),
    );
    expect((await asSam.crew.group(groupId)).ownerId, sam.id);

    await asSam.crew.transferOwnership(groupId, jordan.id);
    final asMember = await asSam.crew.group(groupId);
    expect(asMember.ownerId, jordan.id);
    expect(asMember.members.map((m) => m.id), contains(sam.id));
    // A member now: the owner's rename and removal are refused him.
    await expectLater(
      asSam.crew.renameGroup(groupId, 'Mine now'),
      failsWith(CrewProblem.notTheOwner),
    );
    await expectLater(
      asSam.crew.removeMember(groupId, taylor.id),
      failsWith(CrewProblem.notTheOwner),
    );

    await asSam.crew.leaveGroup(groupId);
    expect(await asSam.crew.myGroupId(sam.id), isNull);
    await expectLater(
      asSam.crew.group(groupId),
      failsWith(CrewProblem.notAMember),
    );

    // Back in, and the group is his again.
    await bringIn(asJordan, asSam);
    await asJordan.crew.transferOwnership(groupId, sam.id);
    expect((await asSam.crew.group(groupId)).ownerId, sam.id);
  });

  test('line 2: a removed member\'s reads are refused at once, and a new '
      'code lets her back to the events', () async {
    final eventId = randomUuid(Random(8));
    await asSam.events.create(
      groupId,
      EventDraft(title: 'Game night', day: const CalendarDay(2030, 1, 15)),
      zone: FakeTimeZone.central,
      eventId: eventId,
    );
    expect((await asTaylor.events.event(eventId)).event.title, 'Game night');
    expect(
      (await asTaylor.events.upcoming(
        groupId,
        DateTime.utc(2029, 12, 1),
      )).map((detail) => detail.event.id),
      contains(eventId),
    );

    await asSam.crew.removeMember(groupId, taylor.id);
    expect(await asTaylor.crew.myGroupId(taylor.id), isNull);
    await expectLater(
      asTaylor.crew.group(groupId),
      failsWith(CrewProblem.notAMember),
    );
    await expectLater(
      asTaylor.events.event(eventId),
      throwsA(isA<EventsFailure>()),
    );
    expect(
      await asTaylor.events.upcoming(groupId, DateTime.utc(2029, 12, 1)),
      isEmpty,
    );
    expect(await asTaylor.events.hasAnyEvent(groupId), isFalse);
    // And she can't read the rows themselves.
    expect(await asTaylor.client.from('events').select('id'), isEmpty);
    // Memberships: her own row only (it is how her phone hears she was
    // removed), none of the group's.
    final memberships = await asTaylor.client
        .from('memberships')
        .select('user_id');
    expect(memberships.map((row) => row['user_id']), everyElement(taylor.id));

    // With a code made after, she is back, and reads the events.
    final fresh = await asSam.crew.replaceInvite(groupId);
    expect(await asTaylor.crew.joinGroup(fresh.code), groupId);
    expect((await asTaylor.events.event(eventId)).event.title, 'Game night');
  });

  test('line 3: after a new code is made, the old one is refused, to a '
      'newcomer and to someone who was removed', () async {
    final old = await asSam.crew.invite(groupId);
    final fresh = await asSam.crew.replaceInvite(groupId);
    expect(fresh.code, isNot(old.code));
    expect(await asJordan.crew.invite(groupId), fresh);

    // Alex was never in the group.
    await expectLater(
      asAlex.crew.joinGroup(old.code),
      failsWith(CrewProblem.codeExpired),
    );
    expect(await asAlex.crew.myGroupId(alex.id), isNull);

    // Taylor, removed with the old code in her messages.
    await asSam.crew.removeMember(groupId, taylor.id);
    await expectLater(
      asTaylor.crew.joinGroup(old.code),
      failsWith(CrewProblem.codeExpired),
    );
    expect(await asTaylor.crew.myGroupId(taylor.id), isNull);
    // Removing her also ended the code made before it, which she may have
    // seen; only a code made after lets her back.
    await expectLater(
      asTaylor.crew.joinGroup(fresh.code),
      failsWith(CrewProblem.codeExpired),
    );
    final after = await asSam.crew.invite(groupId);
    expect(after.code, isNot(anyOf(old.code, fresh.code)));
    expect(await asTaylor.crew.joinGroup(after.code), groupId);
  });

  test('line 4: only Jordan reads his block of Taylor; Taylor and everyone '
      'else read none', () async {
    final jordans = blocksOf(asJordan);
    await jordans.block(blockerId: jordan.id, personId: taylor.id);
    expect(
      await jordans.isBlocked(blockerId: jordan.id, personId: taylor.id),
      isTrue,
    );
    expect(
      await asJordan.client.from('blocks').select('blocker_id, blocked_id'),
      hasLength(1),
    );

    // Taylor can't tell: no row, whoever she asks as.
    expect(await asTaylor.client.from('blocks').select(), isEmpty);
    expect(
      await blocksOf(
        asTaylor,
      ).isBlocked(blockerId: jordan.id, personId: taylor.id),
      isFalse,
    );
    // Nor can anyone else in the group, or outside it.
    expect(await asSam.client.from('blocks').select(), isEmpty);
    expect(await asAlex.client.from('blocks').select(), isEmpty);
    // Signed out, the table is closed.
    await expectLater(
      stack.signedOut().from('blocks').select(),
      refusedWith(permissionDenied),
    );
    // Taylor can't remove it, and sees the group as before.
    await asTaylor.client.from('blocks').delete().eq('blocker_id', jordan.id);
    expect(
      await jordans.isBlocked(blockerId: jordan.id, personId: taylor.id),
      isTrue,
    );
    expect((await asTaylor.crew.group(groupId)).members, hasLength(3));

    await jordans.unblock(blockerId: jordan.id, personId: taylor.id);
    expect(await asJordan.client.from('blocks').select(), isEmpty);
  });

  test('line 5: Sam\'s group photo is read by Jordan through a signed link, '
      'and by no one outside', () async {
    final sams = SupabaseGroupPhotoStore(asSam.client, SeededIds(5));
    final jordans = SupabaseGroupPhotoStore(asJordan.client, SeededIds(6));
    final alexs = SupabaseGroupPhotoStore(asAlex.client, SeededIds(7));
    final bytes = Uint8List.fromList(testPhotoBytes);

    // Only the owner uploads.
    await expectLater(
      jordans.upload(groupId, bytes),
      failsWith(CrewProblem.notTheOwner),
    );
    final path = await sams.upload(groupId, bytes);
    expect(path, startsWith('$groupId/'));
    await asSam.crew.setGroupPhoto(groupId, path);

    // Another phone reads the path, and the photo through a link.
    expect((await asJordan.crew.group(groupId)).photoPath, path);
    final link = await jordans.link(path);
    final http = HttpClient();
    addTearDown(http.close);
    final response = await (await http.getUrl(link)).close();
    expect(response.statusCode, 200);
    final received = <int>[];
    await response.forEach(received.addAll);
    expect(received, bytes);

    // Someone outside the group has no link to it.
    await expectLater(alexs.link(path), failsWith(CrewProblem.notAMember));
    await expectLater(
      asAlex.crew.setGroupPhoto(groupId, null),
      failsWith(CrewProblem.notAMember),
    );

    // Put back: no photo, and the file gone.
    await asSam.crew.setGroupPhoto(groupId, null);
    await sams.delete(path);
    expect((await asJordan.crew.group(groupId)).photoPath, isNull);
    await expectLater(jordans.link(path), failsWith(CrewProblem.notAMember));
  });

  test('line 6: nobody reads a birth year, through profiles, memberships, '
      'blocks or the group the app reads', () async {
    Future<Object?> yearsAsRead(LocalPerson reader) =>
        reader.client.from('profiles').select('birth_year').eq('id', jordan.id);
    for (final reader in [asSam, asJordan, asTaylor, asAlex]) {
      await expectLater(
        yearsAsRead(reader),
        refusedWith(permissionDenied),
        reason: reader.person.firstName,
      );
    }
    await expectLater(
      stack.signedOut().from('profiles').select('birth_year'),
      refusedWith(permissionDenied),
    );
    // Through the tables Sprint 8 reads or joins on.
    await expectLater(
      asSam.client.from('memberships').select('user_id, profiles(birth_year)'),
      throwsA(isA<PostgrestException>()),
    );
    await expectLater(
      asSam.client.from('blocks').select('blocker_id, profiles(birth_year)'),
      throwsA(isA<PostgrestException>()),
    );
    // What a phone gets of the group: names and birthdays; its member type
    // has no field for a year.
    final group = await asTaylor.crew.group(groupId);
    for (final member in group.members) {
      expect(member.birthMonth, inInclusiveRange(1, 12));
    }
    // Their own year went in as asked and stays on the server.
    expect(await asJordan.profiles.hasProfile(jordan.id), isTrue);
  });
}
