// The copy of a chat kept on the phone (`ChatThreadCopy`) and its store in
// shared_preferences: every message kind reads back as it was, only the
// newest 200 are kept, and each person's copy of each chat is its own.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_thread.dart';
import 'package:rounds/features/chat/chat_thread_copy.dart';
import 'package:rounds/features/chat/shared_preferences_chat_thread_copies.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:shared_preferences/shared_preferences.dart';

final at = DateTime.utc(2026, 11, 28, 18);

ChatMessage text(int i, {String? author = 'jordan'}) => ChatMessage(
  id: 'm$i',
  room: ChatRoom.event('friendsgiving'),
  authorId: author,
  kind: ChatMessageKind.text,
  body: 'Message $i',
  clientId: 'c$i',
  sentAt: at.add(Duration(minutes: i)),
);

ChatMessage line(String id, ChatLine line) => ChatMessage(
  id: id,
  room: ChatRoom.event('friendsgiving'),
  kind: ChatMessageKind.system,
  body: '',
  clientId: 'line-$id',
  sentAt: at,
  line: line,
);

void main() {
  test('every kind of message reads back as it was kept', () {
    final messages = [
      line(
        'edited',
        ChatLineEdited(
          actorId: 'jordan',
          actorName: 'Jordan',
          time: true,
          place: true,
          start: StartsAt(DateTime.utc(2026, 11, 28, 23)),
          placeName: 'Jordan’s place',
          address: '12 Elm St',
        ),
      ),
      line(
        'cleared',
        ChatLineEdited(
          actorId: 'jordan',
          actorName: null,
          time: false,
          place: true,
          start: StartsAt(DateTime.utc(2026, 11, 28, 23)),
        ),
      ),
      line(
        'picked',
        const ChatLinePicked(
          actorId: 'sam',
          actorName: 'Sam',
          start: StartsOn(CalendarDay(2026, 12, 5)),
        ),
      ),
      line(
        'cancelled',
        const ChatLineCancelled(actorId: 'sam', actorName: 'Sam'),
      ),
      text(1),
      text(2, author: 'sam'),
    ];
    final copy = ChatThreadCopy.of(
      ChatThread(messages: messages, reported: {'m1'}, muted: true),
    );

    final back = ChatThreadCopy.fromJson(copy.toJson());

    expect(back.messages, messages);
    expect(back.reported, {'m1'});
    expect(back.muted, isTrue);
    expect(back.thread.firstUnreadId, isNull);
  });

  test('only the newest 200 messages are kept, with the reports among '
      'them', () {
    final messages = [for (var i = 0; i < 250; i++) text(i)];
    final copy = ChatThreadCopy.of(
      ChatThread(messages: messages, reported: {'m10', 'm240'}, muted: false),
    );

    expect(copy.messages, hasLength(ChatThreadCopy.keptMessages));
    expect(copy.messages.first.id, 'm50');
    expect(copy.messages.last.id, 'm249');
    expect(copy.reported, {'m240'});
  });

  group('in shared_preferences', () {
    const store = SharedPreferencesChatThreadCopies();
    final copy = ChatThreadCopy.of(
      ChatThread(messages: [text(1)], reported: const {}, muted: false),
    );

    setUp(() => SharedPreferences.setMockInitialValues({}));

    test("each person's copy of each chat is its own, and a keep replaces "
        'the one before', () async {
      await store.keep(
        personId: 'sam',
        room: ChatRoom.event('friendsgiving'),
        copy: copy,
      );
      final later = ChatThreadCopy.of(
        ChatThread(messages: const [], reported: const {}, muted: true),
      );
      await store.keep(
        personId: 'sam',
        room: ChatRoom.event('friendsgiving'),
        copy: later,
      );

      final sams = await store.read(
        personId: 'sam',
        room: ChatRoom.event('friendsgiving'),
      );
      expect(sams!.messages, isEmpty);
      expect(sams.muted, isTrue);
      expect(
        await store.read(
          personId: 'jordan',
          room: ChatRoom.event('friendsgiving'),
        ),
        isNull,
      );
      expect(
        await store.read(personId: 'sam', room: ChatRoom.event('game-night')),
        isNull,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString(
          SharedPreferencesChatThreadCopies.keyFor(
            personId: 'sam',
            room: ChatRoom.event('friendsgiving'),
          ),
        ),
        isNotNull,
      );
    });

    test('a copy that can\'t be read is none', () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesChatThreadCopies.keyFor(
          personId: 'sam',
          room: ChatRoom.event('friendsgiving'),
        ): '{"messages": "not a list"}',
      });
      expect(
        await store.read(
          personId: 'sam',
          room: ChatRoom.event('friendsgiving'),
        ),
        isNull,
      );
    });
  });
}
