// limits-1 Part B: a reaction that is any emoji, as the phone keeps it and
// as Supabase sees it. The emoji itself is the reaction's name on the
// wire; a heart with and without its colour mark are two texts that count
// as one; the server's "this group has no Rounds+" (RD105) is told apart
// from every other refusal, so the phone can say nothing.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/chat/supabase_chat_changes.dart';
import 'package:rounds/features/chat/supabase_chat_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_postgrest.dart';

void main() {
  group('a reaction\'s name on the wire', () {
    test('is one of the six names, or the emoji itself', () {
      for (final six in ChatReaction.values) {
        expect(ChatReaction.fromWire(six.wireName), six);
      }
      expect(ChatReaction.values, hasLength(6));
      expect(ChatReaction.fromWire('🥧'), const EmojiReaction('🥧'));
      expect(const EmojiReaction('🥧').wireName, '🥧');
      expect(ChatReaction.fromWire('👨‍👩‍👧‍👦')?.wireName, '👨‍👩‍👧‍👦');
    });

    test('anything else is a reaction this build doesn\'t know', () {
      for (final other in ['fire', '', 'a', '🥧🥧', '🥧 ', 7, null]) {
        expect(ChatReaction.fromWire(other), isNull, reason: '$other');
      }
    });

    test('an emoji is sent as the keyboard gave it, and a heart with and '
        'without its colour mark count as one', () {
      const marked = EmojiReaction('❤️');
      const plain = EmojiReaction('❤');
      expect(marked.wireName, isNot(plain.wireName));
      expect(marked, plain);
      expect(marked.hashCode, plain.hashCode);
      expect(marked, isNot(const EmojiReaction('🧡')));
      expect(marked, isNot(ChatReaction.love));

      final reactions = ChatReactions({'riley': marked, 'alex': plain});
      expect(reactions.counts, {marked: 2});
      // Shown as it was first given.
      expect((reactions.givenOrder.single as EmojiReaction).emoji, '❤️');
    });

    test('badges count the six in the row\'s order, then each emoji in the '
        'order it was first given', () {
      final reactions = ChatReactions({
        'riley': const EmojiReaction('🎉'),
        'alex': ChatReaction.haha,
        'sam': const EmojiReaction('🥧'),
        'jordan': ChatReaction.like,
        'casey': const EmojiReaction('🎉'),
      });
      expect(reactions.counts.entries.map((e) => (e.key, e.value)), [
        (ChatReaction.like, 1),
        (ChatReaction.haha, 1),
        (const EmojiReaction('🎉'), 2),
        (const EmojiReaction('🥧'), 1),
      ]);
    });

    test('the phone\'s copy of a thread keeps an emoji', () {
      final reactions = ChatReactions({
        'riley': const EmojiReaction('🥧'),
        'alex': ChatReaction.love,
      });
      expect(reactions.toJson(), {'riley': '🥧', 'alex': 'love'});
      expect(ChatReactions.fromJson(reactions.toJson()), reactions);
    });
  });

  group('as Supabase sees it', () {
    late FakePostgrest server;
    late SupabaseChatRepository chat;

    setUp(() async {
      server = await FakePostgrest.start();
      chat = SupabaseChatRepository(server.client);
    });
    tearDown(() => server.stop());

    test('react sends the emoji itself as the reaction, in an event\'s chat '
        'and a crew chat', () async {
      server.answer = (_) => (status: 200, body: <String, dynamic>{});
      await chat.react(
        const ChatRoom.event('e1'),
        'm1',
        const EmojiReaction('🥧'),
      );
      await chat.react(
        const ChatRoom.group('g1'),
        'm2',
        const EmojiReaction('❤️'),
      );
      expect(
        [for (final request in server.seen) request.target],
        ['rpc/react_to_message', 'rpc/react_to_group_message'],
      );
      expect(
        [for (final request in server.seen) request.body],
        [
          {'message_id': 'm1', 'reaction': '🥧'},
          {'message_id': 'm2', 'reaction': '❤️'},
        ],
      );
    });

    test('RD105, the group has no Rounds+, is its own failure; a text that '
        'isn\'t one emoji (23514) is refused like any other', () async {
      server.answer = (_) => postgrestError('RD105');
      await expectLater(
        chat.react(const ChatRoom.event('e1'), 'm1', const EmojiReaction('🥧')),
        throwsA(
          isA<ChatPlusOnly>().having(
            (failure) => failure.kind,
            'kind',
            ChatFailureKind.refused,
          ),
        ),
      );
      server.answer = (_) => postgrestError('23514');
      await expectLater(
        chat.react(const ChatRoom.event('e1'), 'm1', const EmojiReaction('🥧')),
        throwsA(
          isA<ChatFailure>()
              .having(
                (failure) => failure,
                'not Rounds+',
                isNot(isA<ChatPlusOnly>()),
              )
              .having(
                (failure) => failure.kind,
                'kind',
                ChatFailureKind.refused,
              ),
        ),
      );
    });

    test('a page\'s reactions and Who reacted read an emoji', () async {
      const messageRow = {
        'id': 'm1',
        'event_id': 'e1',
        'user_id': 'sam',
        'kind': 'text',
        'body': 'I’ll bring the pie.',
        'client_id': 'c1',
        'reply_to_id': null,
        'data': <String, dynamic>{},
        'created_at': '2026-11-28T17:58:00+00:00',
      };
      server.answer = (request) => request.target == 'message_reactions'
          ? (
              status: 200,
              body: [
                {'message_id': 'm1', 'user_id': 'riley', 'reaction': '🥧'},
                {'message_id': 'm1', 'user_id': 'alex', 'reaction': 'love'},
              ],
            )
          : (status: 200, body: [messageRow]);
      final page = await chat.messages(const ChatRoom.event('e1'));
      expect(page.single.reactions.byPerson, {
        'riley': const EmojiReaction('🥧'),
        'alex': ChatReaction.love,
      });

      server.answer = (_) => (
        status: 200,
        body: [
          {'user_id': 'riley', 'reaction': '🥧'},
        ],
      );
      expect(await chat.whoReacted(const ChatRoom.event('e1'), 'm1'), [
        (userId: 'riley', reaction: const EmojiReaction('🥧')),
      ]);
    });

    test('an emoji heard on Realtime carries itself', () {
      final change = SupabaseChatChanges.reactionChangeOf(
        PostgresChangePayload(
          schema: 'public',
          table: 'message_reactions',
          commitTimestamp: DateTime.utc(2026, 11, 28, 18),
          eventType: PostgresChangeEvent.insert,
          newRecord: const {
            'message_id': 'm1',
            'user_id': 'riley',
            'reaction': '🥧',
          },
          oldRecord: const {},
          errors: null,
        ),
      );
      expect(
        change,
        const ChatReactionChange(
          messageId: 'm1',
          userId: 'riley',
          reaction: EmojiReaction('🥧'),
        ),
      );
    });
  });
}
