// Sprint 9's "Done when" lines that need the real server, through the app's
// real ChatRepository (SupabaseChatRepository) on the real SupabaseClient and
// Supabase Realtime, against the LOCAL stack, as the test people. The fakes'
// tests prove the screens (test/features/chat/chat_done_when_test.dart); the
// database's own rules are supabase/tests/event_chat_access_test.sql,
// event_chat_flow_test.sql, chat_lines_and_clear_test.sql and
// chat_pushes_test.sql. This proves the same lines through the code the app
// runs:
//
//   1. "A message sent on one phone shows on another within a couple of
//      seconds, with no pull down." Jordan listens to the chat (changes);
//      Sam sends; Jordan's stream fires within 2 seconds of the send
//      returning and messages shows it.
//   2. "A message typed offline goes out once ... never twice." A send
//      retried with the same clientId, as the outbox does when the first
//      answer was lost, posts once, however many times it is sent. (The
//      outbox and the airplane-mode case are the fakes' test and a phone
//      step.)
//   3. "A reported message is hidden for the reporter only, and a blocked
//      person's messages for the blocker only." Sam reports Jordan's
//      message: Sam's reports list it and nobody else's does. Taylor blocks
//      Jordan: Taylor's thread has none of Jordan's messages, Sam's does.
//   4. "Seven days after the event ends the messages are gone from the
//      server. Cancelling removes them at once." Cancelling clears the
//      chat for a member the next time they read it, leaving the grey
//      line, and a send is refused. The 7-day clear is the database's
//      (chat_lines_and_clear_test.sql); a signed-in person can't run it.
//   5. "A muted chat sends no push." The bell's mute saves for the person
//      who pressed it and nobody else. Whether a push is sent is
//      chat_pushes_test.sql, and a real phone needs Firebase.
//   6. "Someone outside the group can't read or post." Alex, in no group,
//      reads nothing, can't post, mute, read, delete or report, hears
//      nothing live, and a signed-out caller is refused.
//
// Run it with the local stack up (supabase start; Realtime is on in
// supabase/config.toml) and a freshly reset database (supabase db reset:
// no profiles, no groups):
//   flutter test --tags local_stack --run-skipped test/local_stack/event_chat_local_stack_test.dart
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
//
// It signs in as the seed's test people with the local-only password, and
// reads the address and publishable key from `supabase status`
// (test/local_stack/local_stack.dart). No key that bypasses row-level
// security.
//
// It leaves the local data as the other local-stack files expect it: Sam
// owns The Usuals with Jordan and Taylor in it, nobody has a block, and
// Alex is in no group. It leaves two events with a few messages in them,
// one of them cancelled, so a second run needs `supabase db reset` first
// (its ids come from a seeded source, so a second run finds them made, and
// line 4 finds the cancelled one already cancelled).
@Tags(['local_stack'])
library;

import 'dart:async';
import 'dart:math' show Random;

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/ids/random_uuid.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/chat/supabase_chat_repository.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/member/supabase_blocks_repository.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/fake_time_zone.dart';
import 'local_stack.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final taylor = testPeople[6];

/// The two events' ids, from seeded sources so every run picks the same.
final chatEventId = randomUuid(Random(20261209));
final cancelEventId = randomUuid(Random(20261210));

/// "Within a couple of seconds", the Done when line's own number.
const aCoupleOfSeconds = Duration(seconds: 2);

/// Long enough for a channel to join on this computer's stack.
const joinsWithin = Duration(seconds: 10);

/// After a stream's join signal Realtime still takes a moment to start
/// sending the table's changes; a message posted inside it is missed (the
/// screen reads again on each join, so it is only ever a message sent
/// between that read and the channel being ready). A phone is never that
/// quick after opening a chat, and the test waits it out. The first
/// channel after a reset is the slowest.
const channelReady = Duration(seconds: 4);

/// How long an outsider is given to hear something they mustn't.
const quietFor = Duration(seconds: 5);

/// A chat's change signals as they come, so a test can wait for the next
/// one or see that none came.
class Heard {
  Heard(Stream<void> stream) {
    _listening = stream.listen((_) {
      count++;
      _next?.complete();
      _next = null;
    });
  }

  late final StreamSubscription<void> _listening;
  Completer<void>? _next;
  int count = 0;

  Future<void> next(Duration within) {
    final waiting = _next ??= Completer<void>();
    return waiting.future.timeout(within);
  }

  Future<void> close() => _listening.cancel();
}

Matcher failsWith(ChatFailureKind kind) =>
    throwsA(isA<ChatFailure>().having((f) => f.kind, 'kind', kind));

void main() {
  late LocalStack stack;
  late LocalPerson asSam;
  late LocalPerson asJordan;
  late LocalPerson asAlex;
  late LocalPerson asTaylor;
  late ChatRepository sams;
  late ChatRepository jordans;
  late ChatRepository alexs;
  late ChatRepository taylors;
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

  Future<void> bringIn(LocalPerson person) async {
    if (await person.crew.myGroupId(person.id) != null) return;
    final invite = await asSam.crew.invite(groupId);
    expect(await person.crew.joinGroup(invite.code), groupId);
  }

  Future<void> makeEvent(String id, String title) => asSam.events.create(
    groupId,
    EventDraft(title: title, day: const CalendarDay(2030, 1, 15)),
    zone: FakeTimeZone.central,
    eventId: id,
  );

  setUpAll(() async {
    stack = await LocalStack.find();
    asSam = await stack.signInAs(sam);
    asJordan = await stack.signInAs(jordan);
    asAlex = await stack.signInAs(alex);
    asTaylor = await stack.signInAs(taylor);
    sams = SupabaseChatRepository(asSam.client);
    jordans = SupabaseChatRepository(asJordan.client);
    alexs = SupabaseChatRepository(asAlex.client);
    taylors = SupabaseChatRepository(asTaylor.client);
    await saveProfile(asSam, 3, 14);
    await saveProfile(asJordan, 7, 2);
    await saveProfile(asAlex, 11, 30);
    await saveProfile(asTaylor, 5, 9);

    // The Usuals: Sam, who owns it, with Jordan and Taylor in it.
    var existing = await asSam.crew.myGroupId(sam.id);
    if (existing == null) {
      try {
        existing = await asSam.crew.startGroup('The Usuals');
      } on CrewFailure catch (failure) {
        fail('Sam could not start a group: ${failure.problem}');
      }
    }
    groupId = existing;
    await bringIn(asJordan);
    await bringIn(asTaylor);
    expect(
      await asAlex.crew.myGroupId(alex.id),
      isNull,
      reason: 'Alex must be in no group. Run supabase db reset.',
    );
    await makeEvent(chatEventId, 'Game night');
    await makeEvent(cancelEventId, 'Board games');
  });
  tearDownAll(() => stack.close());

  test('line 1: Sam sends, Jordan\'s changes stream fires within 2 seconds '
      'of the send, and messages shows it', () async {
    final heard = Heard(jordans.changes(ChatRoom.event(chatEventId)));
    addTearDown(heard.close);
    // It fires once as it joins.
    await heard.next(joinsWithin);
    await Future<void>.delayed(channelReady);

    final arrives = heard.next(aCoupleOfSeconds + const Duration(seconds: 10));
    final clock = Stopwatch()..start();
    final sent = await sams.send(
      room: ChatRoom.event(chatEventId),
      clientId: randomUuid(Random(1)),
      body: '  Bringing the cards  ',
    );
    final sentAfter = clock.elapsed;
    await arrives;
    final heardAfter = clock.elapsed;
    expect(
      heardAfter - sentAfter,
      lessThan(aCoupleOfSeconds),
      reason: 'the stream fires within a couple of seconds of the send',
    );

    final read = await jordans.messages(ChatRoom.event(chatEventId));
    final shown = read.singleWhere((m) => m.id == sent.id);
    expect(shown.body, 'Bringing the cards', reason: 'trimmed by the server');
    expect(shown.authorId, sam.id);
    expect(shown.kind, ChatMessageKind.text);
  });

  test('line 2: a send retried with the same clientId posts once', () async {
    final clientId = randomUuid(Random(2));
    final before = (await jordans.messages(ChatRoom.event(chatEventId))).length;

    final first = await jordans.send(
      room: ChatRoom.event(chatEventId),
      clientId: clientId,
      body: 'On my way',
    );
    // The answer was lost on its way back, so the phone sends again, and
    // again after reopening.
    final again = await jordans.send(
      room: ChatRoom.event(chatEventId),
      clientId: clientId,
      body: 'On my way',
    );
    final onceMore = await jordans.send(
      room: ChatRoom.event(chatEventId),
      clientId: clientId,
      body: 'On my way',
    );
    expect(again.id, first.id);
    expect(onceMore.id, first.id);

    final read = await sams.messages(ChatRoom.event(chatEventId));
    expect(read.length, before + 1);
    expect(read.where((m) => m.clientId == clientId), hasLength(1));

    // The same id can't be used in another event.
    await expectLater(
      jordans.send(
        room: ChatRoom.event(cancelEventId),
        clientId: clientId,
        body: 'On my way',
      ),
      failsWith(ChatFailureKind.refused),
    );
  });

  test('line 3: a report hides for its reporter only; a block hides for '
      'its blocker only', () async {
    final theirs = await jordans.send(
      room: ChatRoom.event(chatEventId),
      clientId: randomUuid(Random(3)),
      body: 'A message to report',
    );

    // Only the message's sender can't report it; Sam can, and only he reads it
    // as reported.
    await expectLater(
      jordans.report(theirs.room, theirs.id),
      failsWith(ChatFailureKind.notReportable),
    );
    await sams.report(theirs.room, theirs.id);
    expect(await sams.reportedMessageIds(), contains(theirs.id));
    expect(await jordans.reportedMessageIds(), isNot(contains(theirs.id)));
    expect(await taylors.reportedMessageIds(), isNot(contains(theirs.id)));
    expect(await alexs.reportedMessageIds(), isNot(contains(theirs.id)));
    // The sender isn't told, and the message is still there for everyone;
    // the screen is what puts "You reported this message" in its place.
    for (final reader in [sams, jordans, taylors]) {
      expect(
        (await reader.messages(ChatRoom.event(chatEventId))).map((m) => m.id),
        contains(theirs.id),
      );
    }

    // Taylor blocks Jordan: his messages leave Taylor's thread only.
    final blocks = SupabaseBlocksRepository(asTaylor.client);
    addTearDown(
      () => blocks.unblock(blockerId: taylor.id, personId: jordan.id),
    );
    await blocks.block(blockerId: taylor.id, personId: jordan.id);
    final taylorsThread = await taylors.messages(ChatRoom.event(chatEventId));
    expect(taylorsThread.where((m) => m.authorId == jordan.id), isEmpty);
    expect(taylorsThread.where((m) => m.authorId == sam.id), isNotEmpty);
    for (final reader in [sams, jordans]) {
      expect(
        (await reader.messages(
          ChatRoom.event(chatEventId),
        )).where((m) => m.authorId == jordan.id),
        isNotEmpty,
      );
    }
    // Jordan can't tell: his own messages and Sam's are all he reads.
    expect(
      (await jordans.messages(
        ChatRoom.event(chatEventId),
      )).map((m) => m.authorId).toSet(),
      containsAll([sam.id, jordan.id]),
    );
  });

  test('line 4: cancelling clears the chat at once, leaving a grey line, '
      'and nothing more can be sent; no signed-in person runs the 7-day '
      'clear', () async {
    for (var n = 0; n < 3; n++) {
      await (n.isEven ? sams : jordans).send(
        room: ChatRoom.event(cancelEventId),
        clientId: randomUuid(Random(40 + n)),
        body: 'Message $n',
      );
    }
    expect(
      (await taylors.messages(
        ChatRoom.event(cancelEventId),
      )).where((m) => !m.isSystem),
      hasLength(3),
    );

    await asSam.events.cancel(cancelEventId);
    final after = await taylors.messages(ChatRoom.event(cancelEventId));
    expect(after.where((m) => !m.isSystem), isEmpty);
    expect(after.single.isSystem, isTrue);
    expect(
      (await jordans.messages(ChatRoom.event(cancelEventId))).single.isSystem,
      isTrue,
    );

    await expectLater(
      jordans.send(
        room: ChatRoom.event(cancelEventId),
        clientId: randomUuid(Random(50)),
        body: 'Still there?',
      ),
      failsWith(ChatFailureKind.cancelled),
    );

    // The 7-day clear is run by the database's own job, never from a phone.
    for (final person in [asSam, asJordan, asAlex]) {
      await expectLater(
        person.client.rpc('clear_old_chats'),
        throwsA(isA<PostgrestException>()),
        reason: person.person.firstName,
      );
    }
    await expectLater(
      stack.signedOut().rpc('clear_old_chats'),
      throwsA(isA<PostgrestException>()),
    );
  });

  test(
    'line 5: the bell\'s mute saves for the person who pressed it only',
    () async {
      expect(
        (await jordans.summary(ChatRoom.event(chatEventId))).muted,
        isFalse,
      );
      expect(
        await jordans.setMuted(ChatRoom.event(chatEventId), muted: true),
        isTrue,
      );
      addTearDown(
        () => jordans.setMuted(ChatRoom.event(chatEventId), muted: false),
      );
      expect(
        (await jordans.summary(ChatRoom.event(chatEventId))).muted,
        isTrue,
      );
      expect((await sams.summary(ChatRoom.event(chatEventId))).muted, isFalse);
      expect(
        (await taylors.summary(ChatRoom.event(chatEventId))).muted,
        isFalse,
      );
      expect(
        await jordans.setMuted(ChatRoom.event(chatEventId), muted: false),
        isFalse,
      );
      expect(
        (await jordans.summary(ChatRoom.event(chatEventId))).muted,
        isFalse,
      );
    },
  );

  test('line 6: someone in no group reads nothing, posts nothing, hears '
      'nothing, and a signed-out caller is refused', () async {
    final heardByMember = Heard(jordans.changes(ChatRoom.event(chatEventId)));
    final heardByOutsider = Heard(alexs.changes(ChatRoom.event(chatEventId)));
    addTearDown(heardByMember.close);
    addTearDown(heardByOutsider.close);
    await Future.wait([
      heardByMember.next(joinsWithin),
      heardByOutsider.next(joinsWithin),
    ]);
    await Future<void>.delayed(channelReady);
    final joined = heardByOutsider.count;

    final memberHeard = heardByMember.next(joinsWithin);
    final posted = await sams.send(
      room: ChatRoom.event(chatEventId),
      clientId: randomUuid(Random(6)),
      body: 'Only for the group',
    );
    await memberHeard;
    await Future<void>.delayed(quietFor);
    expect(heardByOutsider.count, joined, reason: 'Alex hears no message');

    // Reads: no message at all, however it is asked for.
    expect(await alexs.messages(ChatRoom.event(chatEventId)), isEmpty);
    expect(await asAlex.client.from('event_messages').select('id'), isEmpty);
    expect(await asAlex.client.from('event_chat_state').select(), isEmpty);
    await expectLater(
      alexs.summary(ChatRoom.event(chatEventId)),
      failsWith(ChatFailureKind.notFound),
    );
    // Writes: refused as if the event did not exist.
    await expectLater(
      alexs.send(
        room: ChatRoom.event(chatEventId),
        clientId: randomUuid(Random(7)),
        body: 'Let me in',
      ),
      failsWith(ChatFailureKind.notFound),
    );
    await expectLater(
      alexs.setMuted(ChatRoom.event(chatEventId), muted: true),
      failsWith(ChatFailureKind.notFound),
    );
    await expectLater(
      alexs.markRead(ChatRoom.event(chatEventId)),
      failsWith(ChatFailureKind.notFound),
    );
    await expectLater(
      alexs.delete(posted.room, posted.id),
      failsWith(ChatFailureKind.notFound),
    );
    await expectLater(
      alexs.report(posted.room, posted.id),
      failsWith(ChatFailureKind.notFound),
    );
    // Not by writing the table, either.
    await expectLater(
      asAlex.client.from('event_messages').insert({
        'event_id': chatEventId,
        'user_id': alex.id,
        'kind': 'text',
        'body': 'Direct',
      }),
      throwsA(isA<PostgrestException>()),
    );
    // And Alex never became a member by trying.
    expect(await asAlex.crew.myGroupId(alex.id), isNull);
    expect(
      (await sams.messages(
        ChatRoom.event(chatEventId),
      )).where((m) => m.authorId == alex.id),
      isEmpty,
    );

    // Signed out: refused.
    final signedOut = stack.signedOut();
    final nobody = SupabaseChatRepository(signedOut);
    await expectLater(
      nobody.messages(ChatRoom.event(chatEventId)),
      failsWith(ChatFailureKind.notMember),
    );
    await expectLater(
      nobody.send(
        room: ChatRoom.event(chatEventId),
        clientId: randomUuid(Random(8)),
        body: 'Hello',
      ),
      throwsA(isA<ChatFailure>()),
    );
    await expectLater(
      signedOut.from('event_messages').select(),
      throwsA(isA<PostgrestException>()),
    );
  });
}
