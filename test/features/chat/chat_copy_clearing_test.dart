// A chat's copy on the phone knows when the server clears the chat, and is
// dropped at start-up once that has passed (Sprint 14.5): a past copy, one
// clearing at that very moment, and one from an older build that doesn't
// say go; one still to clear stays.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_thread.dart';
import 'package:rounds/features/chat/chat_thread_copy.dart';
import 'package:rounds/features/chat/shared_preferences_chat_thread_copies.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_group_limits_repository.dart';
import '../../support/fake_limits_repository.dart';
import 'chat_test_kit.dart';

final now = DateTime.utc(2026, 12, 6, 15);

ChatThreadCopy copyClearing(DateTime? clearsAt) => ChatThreadCopy.of(
  ChatThread(
    messages: [
      ChatMessage(
        id: 'm1',
        room: ChatRoom.event('e1'),
        authorId: 'sam',
        kind: ChatMessageKind.text,
        body: 'See you there.',
        clientId: 'c1',
        sentAt: DateTime.utc(2026, 11, 28, 17),
      ),
    ],
    reported: const {},
    muted: false,
  ),
  clearsAt: clearsAt,
);

void main() {
  test('a copy keeps when it clears, in UTC, through its JSON', () {
    final at = DateTime.utc(2026, 12, 6, 6);
    final copy = copyClearing(at.toLocal());
    expect(copy.clearsAt, at);
    expect(copy.clearsAt!.isUtc, isTrue);
    final back = ChatThreadCopy.fromJson(copy.toJson());
    expect(back.clearsAt, at);
    expect(ChatThreadCopy.fromJson(copyClearing(null).toJson()).clearsAt, null);
  });

  test('a copy written before copies knew when they clear reads as not '
      'saying', () {
    final json = copyClearing(null).toJson()..remove('clears_at');
    expect(ChatThreadCopy.fromJson(json).clearsAt, isNull);
  });

  group('dropCleared in shared_preferences', () {
    const store = SharedPreferencesChatThreadCopies();

    setUp(() => SharedPreferences.setMockInitialValues({'theme': 'light'}));

    test('drops past and undated copies, anyone\'s, and keeps the ones '
        'still to clear', () async {
      final kept = {
        ('sam', 'past'): copyClearing(now.subtract(const Duration(days: 1))),
        ('sam', 'now'): copyClearing(now),
        ('jordan', 'undated'): copyClearing(null),
        ('sam', 'future'): copyClearing(now.add(const Duration(days: 2))),
        ('jordan', 'future'): copyClearing(now.add(const Duration(hours: 1))),
      };
      for (final MapEntry(key: (person, event), value: copy) in kept.entries) {
        await store.keep(
          personId: person,
          room: ChatRoom.event(event),
          copy: copy,
        );
      }

      await store.dropCleared(now);

      Future<ChatThreadCopy?> read(String person, String event) =>
          store.read(personId: person, room: ChatRoom.event(event));
      expect(await read('sam', 'past'), isNull);
      expect(await read('sam', 'now'), isNull);
      expect(await read('jordan', 'undated'), isNull);
      expect(
        (await read('sam', 'future'))?.clearsAt,
        kept[('sam', 'future')]!.clearsAt,
      );
      expect(await read('jordan', 'future'), isNotNull);
      // Nothing but the copies is touched.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('theme'), 'light');
    });

    test('drops a copy that can\'t be read', () async {
      final key = SharedPreferencesChatThreadCopies.keyFor(
        personId: 'sam',
        room: ChatRoom.event('friendsgiving'),
      );
      SharedPreferences.setMockInitialValues({key: '{"messages": 3}'});
      await store.dropCleared(now);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(key), isFalse);
    });
  });

  testWidgets('the chat writes its copy with when the server clears it: the '
      'event\'s end and the chat\'s keep days', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.say(id, jordan, 'Door’s open.', central(11, 28, 11));
    await world.open(tester, id);
    // The first read can land before the event does; any read after has it.
    world.chat.announce(id);
    await tester.pumpAndSettle();

    final ends = (await world.events.event(id)).event.endsAt!;
    final copy = world.copies.of(sam.id, id)!;
    expect(
      copy.clearsAt,
      ends.toUtc().add(Duration(days: fakeChatLimits.keepDays)),
    );
  });

  testWidgets('with Rounds+ the copy goes a month after the event '
      '(photos-2)', (tester) async {
    final world = ChatWorld(sam);
    world.groupLimits.byGroup[world.groupId] = fakePlusGroupLimits;
    final id = world.friendsgiving();
    world.say(id, jordan, 'Door’s open.', central(11, 28, 11));
    await world.open(tester, id);
    world.chat.announce(id);
    await tester.pumpAndSettle();

    final ends = (await world.events.event(id)).event.endsAt!;
    expect(
      world.copies.of(sam.id, id)!.clearsAt,
      ends.toUtc().add(Duration(days: fakeEventChatMonth.keepDays)),
    );
  });
}
