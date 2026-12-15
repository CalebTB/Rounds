// Chat piece 1's data on its own: a message's reply, mentions and
// reactions read from rows as the server sends them and kept through the
// phone's copy, copies written before them still read, a kind this build
// doesn't know read as unknown rather than failing, the reactions' counts
// and swaps, and the outbox keeping a reply and its mentions.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/features/chat/chat_card_words.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_outbox.dart';
import 'package:rounds/features/chat/chat_rows.dart';
import 'package:rounds/features/chat/chat_thread.dart';
import 'package:rounds/features/chat/chat_thread_copy.dart';

import '../../support/app_harness.dart' show strings;
import '../../support/fake_time_zone.dart';

Map<String, dynamic> row({
  String id = 'm2',
  String kind = 'text',
  String? replyToId,
  Map<String, dynamic> data = const {},
}) => {
  'id': id,
  'event_id': 'e1',
  'user_id': 'jordan',
  'kind': kind,
  'body': 'Same, see you there.',
  'client_id': 'c2',
  'reply_to_id': replyToId,
  'data': data,
  'created_at': '2026-11-28T00:05:00+00:00',
};

ChatMessage roundTrip(ChatMessage message) =>
    ChatMessage.fromRow(message.toRow());

void main() {
  group('a reply and its mentions', () {
    test('a reply reads the original it answers and who it names', () {
      final message = ChatMessage.fromRow(
        row(
          replyToId: 'm1',
          data: {
            'reply_to': 'm1',
            'mentions': ['sam', 'riley'],
          },
        ),
      );
      expect(message.replyToId, 'm1');
      expect(message.quotedId, 'm1');
      expect(message.isReply, isTrue);
      expect(message.replyGone, isFalse);
      expect(message.mentions, ['sam', 'riley']);
      expect(roundTrip(message), message);
    });

    test('a reply whose original was deleted keeps its quote\'s place: '
        'gone', () {
      final message = ChatMessage.fromRow(row(data: {'reply_to': 'm1'}));
      expect(message.replyToId, isNull);
      expect(message.isReply, isTrue);
      expect(message.replyGone, isTrue);
      expect(roundTrip(message).replyGone, isTrue);
    });

    test('a plain message is no reply, names nobody, and keeps no data', () {
      final message = ChatMessage.fromRow(row());
      expect(message.isReply, isFalse);
      expect(message.replyGone, isFalse);
      expect(message.mentions, isEmpty);
      expect(message.reactions, ChatReactions.none);
      expect(message.toRow()['data'], isNull);
      expect(message.toRow().containsKey('reactions'), isFalse);
      expect(roundTrip(message), message);
    });

    test('a reply or mention it can\'t read is left out, the message '
        'still read', () {
      final message = ChatMessage.fromRow(
        row(
          data: {
            'reply_to': 7,
            'mentions': ['sam', 3, null],
          },
        ),
      );
      expect(message.isReply, isFalse);
      expect(message.mentions, ['sam']);
    });
  });

  group('a kind this build doesn\'t know', () {
    test('reads as unknown, never failing, and keeps through the copy', () {
      // A poll is known from Chat piece 2; a later piece's cost card isn't.
      expect(ChatMessageKind.fromWire('cost'), ChatMessageKind.unknown);
      expect(ChatMessageKind.fromWire(null), ChatMessageKind.unknown);
      final message = ChatMessage.fromRow(
        row(kind: 'cost', data: {'question': 'Pie or cake?'}),
      );
      expect(message.isUnknown, isTrue);
      expect(message.isSystem, isFalse);
      expect(message.line, isNull);
      expect(message.isReply, isFalse);
      expect(roundTrip(message).isUnknown, isTrue);
    });

    test('shows as "Update Rounds to see this" among the rows, the rest '
        'as ever', () {
      final known = ChatMessage.fromRow(row(id: 'm1'));
      final unknown = ChatMessage.fromRow(row(id: 'm2', kind: 'card'));
      final rows = chatRows(
        messages: [known, unknown],
        reported: const {},
        firstUnreadId: null,
        waiting: const [],
        sending: const {},
        viewerId: 'sam',
        zone: FakeTimeZone.central,
      );
      expect(rows.whereType<ChatTextRow>().single.message, known);
      expect(rows.whereType<ChatUnknownRow>().single.message, unknown);
      expect(
        strings.chatUnknownKind(AppConfig.appName),
        'Update Rounds to see this',
      );
    });

    test('as the last message, the Chat card says to update', () {
      final unknown = ChatMessage.fromRow(row(kind: 'card'));
      expect(
        strings.chatCardLine(
          unknown,
          viewerId: 'sam',
          nameOf: (_) => 'Jordan',
          zone: FakeTimeZone.central,
          twentyFourHour: false,
        ),
        strings.chatUnknownKind(AppConfig.appName),
      );
    });
  });

  group('reactions', () {
    test('each reaction has its server name, and an unknown one is none', () {
      expect(
        [for (final reaction in ChatReaction.values) reaction.wireName],
        ['like', 'love', 'dislike', 'haha', 'wow', 'question'],
      );
      expect(ChatReaction.fromWire('haha'), ChatReaction.haha);
      expect(ChatReaction.fromWire('fire'), isNull);
    });

    test('count by reaction in the row\'s order, swap in place, and take '
        'back', () {
      var reactions = ChatReactions({
        'riley': ChatReaction.love,
        'sam': ChatReaction.like,
        'alex': ChatReaction.like,
      });
      expect(reactions.counts, {ChatReaction.like: 2, ChatReaction.love: 1});
      expect(reactions.of('sam'), ChatReaction.like);
      expect(reactions.of(null), isNull);

      reactions = reactions.withReaction('sam', ChatReaction.wow);
      expect(reactions.byPerson.keys, ['riley', 'sam', 'alex']);
      expect(reactions.countOf(ChatReaction.like), 1);
      expect(reactions.of('sam'), ChatReaction.wow);

      reactions = reactions.withReaction('sam', null);
      expect(reactions.of('sam'), isNull);
      expect(reactions.byPerson.keys, ['riley', 'alex']);
      expect(
        reactions.withReaction('jordan', null),
        same(reactions),
        reason: 'taking back none changes nothing',
      );
      expect(
        ChatReactions(const {}).withReaction('sam', null),
        ChatReactions.none,
      );
    });

    test('keep through the phone\'s copy, leaving out one this build '
        'doesn\'t know', () {
      final message = ChatMessage.fromRow(row()).withReactions(
        ChatReactions({'riley': ChatReaction.love, 'sam': ChatReaction.haha}),
      );
      final kept = message.toRow();
      expect(kept['reactions'], {'riley': 'love', 'sam': 'haha'});
      expect(ChatMessage.fromRow(kept), message);
      final newer = {
        ...kept,
        'reactions': {'riley': 'love', 'alex': 'fire'},
      };
      expect(
        ChatMessage.fromRow(newer).reactions,
        ChatReactions({'riley': ChatReaction.love}),
      );
    });
  });

  group('the copy on the phone', () {
    test('keeps replies, mentions and reactions through its stored form', () {
      final original = ChatMessage.fromRow(row(id: 'm1'));
      final reply = ChatMessage.fromRow(
        row(
          id: 'm2',
          replyToId: 'm1',
          data: {
            'reply_to': 'm1',
            'mentions': ['sam'],
          },
        ),
      ).withReactions(ChatReactions({'sam': ChatReaction.like}));
      final gone = ChatMessage.fromRow(row(id: 'm3', data: {'reply_to': 'mx'}));
      final copy = ChatThreadCopy.of(
        ChatThread(
          messages: [original, reply, gone],
          reported: const {},
          muted: false,
        ),
      );
      final back = ChatThreadCopy.fromJson(copy.toJson());
      expect(back.messages, [original, reply, gone]);
      expect(back.messages[2].replyGone, isTrue);
    });

    test('a copy written before chat piece 1 still reads, with no '
        'replies, mentions or reactions', () {
      final old = {
        'messages': [
          {
            'id': 'm1',
            'event_id': 'e1',
            'user_id': 'jordan',
            'kind': 'text',
            'body': 'Old message',
            'client_id': 'c1',
            'data': null,
            'created_at': '2026-11-28T00:05:00.000Z',
          },
        ],
        'reported': <String>[],
        'muted': false,
        'clears_at': null,
      };
      final message = ChatThreadCopy.fromJson(old).messages.single;
      expect(message.body, 'Old message');
      expect(message.isReply, isFalse);
      expect(message.mentions, isEmpty);
      expect(message.reactions, ChatReactions.none);
    });
  });

  group('the outbox', () {
    final createdAt = DateTime.utc(2026, 11, 28, 18);

    test('keeps a reply and its mentions through the stored form', () {
      final entry = ChatOutboxEntry(
        clientId: 'c1',
        room: ChatRoom.event('e1'),
        authorId: 'p1',
        body: 'On it @Sam',
        createdAt: createdAt,
        replyToId: 'm1',
        mentions: const ['sam'],
      );
      expect(ChatOutboxEntry.fromJson(entry.toJson()), entry);
      expect(entry.withFailed(true).replyToId, 'm1');
      expect(entry.withFailed(true).mentions, ['sam']);
    });

    test('an entry stored before replies reads as a plain message', () {
      final entry = ChatOutboxEntry.fromJson({
        'client_id': 'c1',
        'event_id': 'e1',
        'author_id': 'p1',
        'body': 'Waiting',
        'created_at': '2026-11-28T18:00:00.000Z',
        'failed': false,
      });
      expect(entry.replyToId, isNull);
      expect(entry.mentions, isEmpty);
    });
  });
}
