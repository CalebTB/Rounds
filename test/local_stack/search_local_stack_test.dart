// search-1's "Done when" lines that need the real server, through the
// app's real repositories (SupabaseSearchRepository, SupabaseChatRepository)
// on the real SupabaseClient, against the LOCAL stack, as the test people.
// The fakes' tests prove the screens (test/features/search); the database's
// own rules are supabase/tests/search_test.sql. This proves the same lines
// through the code the app runs:
//
//   1. "A word typed finds matching events, messages and places within a
//      second on a group with a year of history."
//   2. "A person never gets a result from a circle or event they aren't
//      in": Alex, in no group, is refused.
//   3. "A free group has no search": the server refuses the call before
//      Rounds+ and after it, and the app reads that as its own answer.
//   6. "A message result lands on the right message, also one more than
//      2,000 messages back": the chat's reads round it and on from it.
//
// Run it with the local stack up (supabase start) and a freshly reset
// database (supabase db reset):
//   flutter test --tags local_stack --run-skipped test/local_stack/search_local_stack_test.dart
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
//
// A year of chat can't be sent through the app's own calls, which only
// write now and only so many an hour, and the test pass's switch is off
// from its migration. Those two are set up in the local database with
// `supabase db query`, which is local unless told otherwise. Everything
// the test checks goes through the app's repositories, as the people.
//
// It leaves the local data as the other local-stack files expect it: Sam
// owns The Usuals with Jordan in it, and Alex is in no group. It leaves
// the year of chat, one event and a Rounds+ that ended.
@Tags(['local_stack'])
library;

import 'dart:io';
import 'dart:math' show Random;

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/ids/random_uuid.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_pages.dart';
import 'package:rounds/features/chat/chat_past.dart';
import 'package:rounds/features/chat/supabase_chat_repository.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:rounds/features/search/search_repository.dart';
import 'package:rounds/features/search/search_results.dart';
import 'package:rounds/features/search/supabase_search_repository.dart';

import '../support/fake_time_zone.dart';
import 'local_stack.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];

final lakeEventId = randomUuid(Random(20261228));

/// "Within a second", the Done when line's own number, there and back.
const aSecond = Duration(seconds: 1);

/// The crew chat's messages, one every three hours over the past year: the
/// first of them is the one searched for.
const yearOfMessages = 2900;
const oldWords = 'Pelican spotted at the jetty';

Matcher failsWith(SearchProblem problem) =>
    throwsA(isA<SearchFailure>().having((f) => f.problem, 'problem', problem));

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
  late SearchRepository sams;
  late SearchRepository jordans;
  late SearchRepository alexs;
  late SupabaseChatRepository jordansChat;
  late String groupId;

  Future<void> saveProfile(LocalPerson person, int month, int day) async {
    if (await person.profiles.hasProfile(person.id)) return;
    await person.profiles.saveProfile(
      person.id,
      ProfileDraft(
        firstName: person.person.firstName,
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
    asJordan = await stack.signInAs(jordan);
    asAlex = await stack.signInAs(alex);
    sams = SupabaseSearchRepository(asSam.client);
    jordans = SupabaseSearchRepository(asJordan.client);
    alexs = SupabaseSearchRepository(asAlex.client);
    jordansChat = SupabaseChatRepository(asJordan.client);
    await saveProfile(asSam, 3, 14);
    await saveProfile(asJordan, 7, 2);
    await saveProfile(asAlex, 11, 30);
    groupId =
        await asSam.crew.myGroupId(sam.id) ??
        await asSam.crew.startGroup('The Usuals');
    if (await asJordan.crew.myGroupId(jordan.id) == null) {
      final invite = await asSam.crew.invite(groupId);
      expect(await asJordan.crew.joinGroup(invite.code), groupId);
    }
    await asSam.events.create(
      groupId,
      EventDraft(
        title: 'Lake day',
        day: const CalendarDay(2030, 6, 15),
        placeName: 'Pelican Point',
      ),
      zone: FakeTimeZone.central,
      eventId: lakeEventId,
    );
    await setUpLocally(
      "update public.app_config set value = 'true' "
      "where key = 'plus_test_switch'",
    );
    // Oldest first. The words searched for are in the first alone, and
    // "towel" in every one, the case an index helps least with.
    await setUpLocally(
      'insert into public.group_messages '
      '(group_id, user_id, kind, body, created_at) '
      "select '$groupId', "
      "case when n % 2 = 0 then '${sam.id}' else '${jordan.id}' end::uuid, "
      "'text', case when n = 1 then '$oldWords' "
      "else 'Bring a towel ' || n end, "
      "now() - interval '364 days' + n * interval '3 hours' "
      'from generate_series(1, $yearOfMessages) n',
    );
    await roundsPlus('off');
  });
  tearDownAll(() => stack.close());

  test('line 3: without Rounds+ the server refuses, and someone outside the '
      'group learns nothing about it', () async {
    await expectLater(
      sams.search(groupId: groupId, query: 'lake'),
      failsWith(SearchProblem.plusOnly),
    );
    await expectLater(
      alexs.search(groupId: groupId, query: 'lake'),
      failsWith(SearchProblem.notAMember),
    );
  });

  group('with Rounds+', () {
    setUpAll(() => roundsPlus('active'));

    test('line 1: a word finds the event, the message and the place, each '
        'within a second', () async {
      for (final query in ['pel', 'pelican', 'towel', 'lake', 'zebra']) {
        final clock = Stopwatch()..start();
        await jordans.search(groupId: groupId, query: query);
        expect(clock.elapsed, lessThan(aSecond), reason: query);
      }
      final found = await jordans.search(groupId: groupId, query: 'Pelican');
      expect(found.events.single.id, lakeEventId);
      expect(found.places.single.placeName, 'Pelican Point');
      expect(found.places.single.lastEventId, lakeEventId);
      expect(found.messages.single.body, oldWords);
      expect(found.messages.single.chat, FoundChat.crew);

      final all = await jordans.search(groupId: groupId, query: 'towel');
      expect(all.messages, hasLength(20));
      expect(all.moreMessages, isTrue);
      expect(all.messages.first.body, 'Bring a towel $yearOfMessages');
    });

    test('line 2: someone in no group is refused', () async {
      await expectLater(
        alexs.search(groupId: groupId, query: 'pelican'),
        failsWith(SearchProblem.notAMember),
      );
    });

    test('line 6: a message more than 2,000 back is read with those round '
        'it, and on to the newest with none missed or twice', () async {
      final found = (await jordans.search(
        groupId: groupId,
        query: 'pelican jetty',
      )).messages.single;
      final room = ChatRoom.group(groupId);
      final message = await jordansChat.message(room, found.id);
      expect(message!.body, oldWords);
      expect(message.sentAt, found.writtenAt);

      final reader = ChatPastReader(jordansChat, room);
      final around = (await reader.around(message))!;
      expect(around.hasNewer, isTrue);
      expect(around.messages.where((one) => one.id == found.id), hasLength(1));

      var shown = around.messages;
      var more = around.hasNewer;
      while (more) {
        final page = await reader.pageAfter(shown.last);
        shown = appendNewerPage(shown, page.messages);
        more = page.hasNewer;
      }
      expect(shown.map((one) => one.id).toSet(), hasLength(shown.length));
      expect(
        [
          for (final one in shown)
            if (one.kind == ChatMessageKind.text) one.body,
        ],
        [
          oldWords,
          for (var n = 2; n <= yearOfMessages; n++) 'Bring a towel $n',
        ],
      );
      for (var i = 1; i < shown.length; i++) {
        expect(compareChatOrder(shown[i - 1], shown[i]), lessThan(0));
      }
    });
  });

  test('line 3: the same once Rounds+ has ended, its days of grace '
      'excepted', () async {
    await roundsPlus('grace');
    final found = await sams.search(groupId: groupId, query: 'pelican');
    expect(found.messages.single.body, oldWords);
    await roundsPlus('lapsed');
    await expectLater(
      sams.search(groupId: groupId, query: 'pelican'),
      failsWith(SearchProblem.plusOnly),
    );
  });
}
