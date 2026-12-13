// Chat piece 1's thread state (Done when 4 and 11): each message's
// reactions read with its page; a friend's reaction heard live landing on
// its message in place, with no read again and no jump; the signed-in
// person's own shown at once, put back when the server doesn't take it,
// and never sent offline; a message of a kind this build can't show
// reading "Update Rounds to see this" with the chat working round it; and
// a reply's quote resolved to its original, deleted or hidden. The fake
// repository's live streams stand in for Realtime.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_quote.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/chat/chat_thread_controller.dart';

import '../../support/app_harness.dart' show strings;
import 'chat_test_kit.dart';
import 'chat_thread_kit.dart';

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(ChatScreen)));

ChatThreadController controllerOf(WidgetTester tester, String eventId) =>
    containerOf(
      tester,
    ).read(chatThreadProvider(ChatRoom.event(eventId)).notifier);

List<ChatMessage> shownIn(WidgetTester tester, String eventId) => containerOf(
  tester,
).read(chatThreadProvider(ChatRoom.event(eventId))).thread!.messages;

ChatMessage shown(WidgetTester tester, String eventId, String messageId) =>
    shownIn(tester, eventId).singleWhere((message) => message.id == messageId);

void main() {
  testWidgets('the thread opens with each message\'s reactions, read once '
      'with its page', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    final first = world.say(id, jordan, 'Bringing pie', central(11, 28, 11));
    world.say(id, riley, 'Yes!', central(11, 28, 11, 1));
    world.chat
      ..addReaction(first.id, riley.id, ChatReaction.love)
      ..addReaction(first.id, sam.id, ChatReaction.like);
    await world.open(tester, id);

    final reactions = shown(tester, id, first.id).reactions;
    expect(reactions.counts, {ChatReaction.like: 1, ChatReaction.love: 1});
    expect(reactions.of(sam.id), ChatReaction.like);
    expect(world.chat.reactionReads, world.chat.pages.length);
  });

  testWidgets('a friend\'s reaction, swap and take-back land on their '
      'message in place, with no read again', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    final pie = world.say(id, jordan, 'Bringing pie', central(11, 28, 11));
    final other = world.say(id, riley, 'Yes!', central(11, 28, 11, 1));
    await world.open(tester, id);
    final reads = world.chat.messageReads;
    final scrolled = threadPosition(tester).pixels;
    final otherBefore = shown(tester, id, other.id);

    void hear(ChatReaction? reaction) => world.chat.announceReaction(
      ChatReactionChange(
        messageId: pie.id,
        userId: riley.id,
        reaction: reaction,
      ),
    );

    hear(ChatReaction.love);
    await tester.pumpAndSettle();
    expect(shown(tester, id, pie.id).reactions.of(riley.id), ChatReaction.love);

    hear(ChatReaction.wow);
    await tester.pumpAndSettle();
    expect(shown(tester, id, pie.id).reactions.counts, {ChatReaction.wow: 1});

    hear(null);
    await tester.pumpAndSettle();
    expect(shown(tester, id, pie.id).reactions, ChatReactions.none);

    expect(world.chat.messageReads, reads, reason: 'never read again');
    expect(threadPosition(tester).pixels, scrolled, reason: 'no jump');
    expect(shown(tester, id, other.id), same(otherBefore));
  });

  testWidgets('a take-back for a message the thread doesn\'t hold, and a '
      'reaction in another chat, change nothing', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    final elsewhere = world.friendsgiving(id: 'game-night');
    world.say(id, jordan, 'Bringing pie', central(11, 28, 11));
    final away = world.say(elsewhere, riley, 'Hi', central(11, 28, 11));
    await world.open(tester, id);
    final before = containerOf(
      tester,
    ).read(chatThreadProvider(ChatRoom.event(id))).thread;

    world.chat
      ..announceReaction(
        ChatReactionChange(
          messageId: away.id,
          userId: riley.id,
          reaction: ChatReaction.like,
        ),
      )
      ..announceReaction(
        ChatReactionChange(messageId: away.id, userId: riley.id),
      );
    await tester.pumpAndSettle();
    expect(
      containerOf(tester).read(chatThreadProvider(ChatRoom.event(id))).thread,
      same(before),
    );
  });

  testWidgets('picking a reaction shows at once, then is sent; picking it '
      'again takes it back', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    final pie = world.say(id, jordan, 'Bringing pie', central(11, 28, 11));
    await world.open(tester, id);
    final controller = controllerOf(tester, id);

    final hold = world.chat.reactHold = Completer<void>();
    final picked = controller.react(pie.id, ChatReaction.haha);
    await tester.pump();
    expect(shown(tester, id, pie.id).reactions.of(sam.id), ChatReaction.haha);
    hold.complete();
    world.chat.reactHold = null;
    expect(await picked, isTrue);
    await tester.pumpAndSettle();
    expect(world.chat.reactionsOn(pie.id).of(sam.id), ChatReaction.haha);
    expect(shown(tester, id, pie.id).reactions.of(sam.id), ChatReaction.haha);

    expect(await controller.react(pie.id, ChatReaction.haha), isTrue);
    await tester.pumpAndSettle();
    expect(shown(tester, id, pie.id).reactions.of(sam.id), isNull);
    expect(world.chat.reacts, [
      (messageId: pie.id, reaction: ChatReaction.haha),
      (messageId: pie.id, reaction: null),
    ]);
  });

  testWidgets('a reaction the server doesn\'t take is put back as it was, '
      'and says so for the toast', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    final pie = world.say(id, jordan, 'Bringing pie', central(11, 28, 11));
    world.chat.addReaction(pie.id, sam.id, ChatReaction.love);
    await world.open(tester, id);

    world.chat.reactFailure = const ChatFailure(ChatFailureKind.refused);
    expect(
      await controllerOf(tester, id).react(pie.id, ChatReaction.wow),
      isFalse,
    );
    await tester.pumpAndSettle();
    expect(shown(tester, id, pie.id).reactions.of(sam.id), ChatReaction.love);
    expect(
      await controllerOf(tester, id).takeBack(pie.id),
      isFalse,
      reason: 'a take-back that fails is put back too',
    );
    expect(shown(tester, id, pie.id).reactions.of(sam.id), ChatReaction.love);
  });

  testWidgets('a read that lands while a reaction is on its way keeps it, '
      'and its own echo changes nothing', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    final pie = world.say(id, jordan, 'Bringing pie', central(11, 28, 11));
    await world.open(tester, id);
    final controller = controllerOf(tester, id);

    final hold = world.chat.reactHold = Completer<void>();
    final picked = controller.react(pie.id, ChatReaction.like);
    world.say(id, riley, 'On my way', central(11, 28, 12));
    world.chat.announce(id);
    await tester.pumpAndSettle();
    expect(inChat(find.text('On my way')), findsOneWidget);
    expect(shown(tester, id, pie.id).reactions.of(sam.id), ChatReaction.like);

    hold.complete();
    world.chat.reactHold = null;
    expect(await picked, isTrue);
    await tester.pumpAndSettle();
    expect(shown(tester, id, pie.id).reactions.counts, {ChatReaction.like: 1});
  });

  testWidgets('offline, reacting is off and nothing is sent', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    final pie = world.say(id, jordan, 'Bringing pie', central(11, 28, 11));
    await world.open(tester, id);
    expect(containerOf(tester).read(chatCanReactProvider), isTrue);

    world.online.online = false;
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(chatCanReactProvider), isFalse);
    expect(
      await controllerOf(tester, id).react(pie.id, ChatReaction.like),
      isFalse,
    );
    expect(world.chat.reacts, isEmpty);
    expect(shown(tester, id, pie.id).reactions, ChatReactions.none);
  });

  testWidgets('a message of a kind this build can\'t show reads "Update '
      'Rounds to see this", the chat working round it, and takes no '
      'reaction', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.say(id, jordan, 'Bringing pie', central(11, 28, 11));
    final card = world.chat.addMessage(
      ChatMessage.fromRow({
        'id': 'card-1',
        'event_id': id,
        'user_id': jordan.id,
        'kind': 'poll',
        'body': '',
        'client_id': 'card-client',
        'data': {'question': 'Pie or cake?'},
        'created_at': central(11, 28, 11, 5).toUtc().toIso8601String(),
      }),
    );
    world.say(id, riley, 'Pie!', central(11, 28, 11, 10));
    await world.open(tester, id);

    expect(
      inChat(find.text(strings.chatUnknownKind(AppConfig.appName))),
      findsOneWidget,
    );
    expect(inChat(find.text('Bringing pie')), findsOneWidget);
    expect(inChat(find.text('Pie!')), findsOneWidget);
    expect(
      await controllerOf(tester, id).react(card.id, ChatReaction.like),
      isFalse,
    );
    expect(world.chat.reacts, isEmpty);
  });

  group('a reply\'s quote', () {
    Future<ChatQuote?> quoteOf(WidgetTester tester, ChatMessage reply) async {
      final container = containerOf(tester);
      final kept = container.listen(
        chatQuoteProvider(reply.replyOf),
        (_, _) {},
      );
      addTearDown(kept.close);
      await tester.pumpAndSettle();
      return kept.read();
    }

    testWidgets('shows its original from the thread, by its first line', (
      tester,
    ) async {
      final world = ChatWorld(sam);
      final id = world.friendsgiving();
      final original = world.say(
        id,
        jordan,
        '\nBringing pie\nand cream',
        central(11, 28, 11),
      );
      final reply = world.chat.addText(
        id,
        authorId: riley.id,
        body: 'Yes!',
        sentAt: central(11, 28, 11, 1),
        replyToId: original.id,
      );
      await world.open(tester, id);

      final quote = await quoteOf(tester, reply);
      expect(quote, isA<ChatQuoteShown>());
      quote as ChatQuoteShown;
      expect(quote.original.id, original.id);
      expect(quote.firstLine, 'Bringing pie');
      expect(world.chat.messageLookups, isEmpty);
    });

    testWidgets('reads "deleted" when its original is gone, and "hidden" '
        'when the person reported it', (tester) async {
      final world = ChatWorld(sam);
      final id = world.friendsgiving();
      final original = world.say(id, jordan, 'Hmm', central(11, 28, 11));
      world.chat.reported.add(original.id);
      final reply = world.chat.addText(
        id,
        authorId: riley.id,
        body: 'Ha',
        sentAt: central(11, 28, 11, 1),
        replyToId: original.id,
      );
      final gone = world.chat.addMessage(
        ChatMessage.fromRow({
          ...reply.toRow(),
          'id': 'gone-reply',
          'client_id': 'gone-client',
          'reply_to_id': null,
          'data': {'reply_to': 'deleted-one'},
        }),
      );
      await world.open(tester, id);

      expect(await quoteOf(tester, gone), const ChatQuoteDeleted());
      expect(await quoteOf(tester, reply), const ChatQuoteHidden());
      expect(world.chat.messageLookups, isEmpty);
    });

    testWidgets('reads an original outside the thread once by its id, and '
        'one the server won\'t give, a blocked sender\'s, is hidden', (
      tester,
    ) async {
      final world = ChatWorld(sam);
      final id = world.friendsgiving();
      final old = world.say(id, jordan, 'Who has chairs?', central(11, 27, 9));
      final blocked = world.say(id, alex, 'Me', central(11, 27, 9, 1));
      world.chat.hidden.add(blocked.id);
      for (var minute = 0; minute < chatPageSize; minute++) {
        world.say(
          id,
          riley,
          'Filler $minute',
          central(11, 28, 8 + minute ~/ 60, minute % 60),
        );
      }
      final toOld = world.chat.addText(
        id,
        authorId: sam.id,
        body: 'I do',
        sentAt: central(11, 28, 11),
        replyToId: old.id,
      );
      final toBlocked = world.chat.addText(
        id,
        authorId: sam.id,
        body: 'Thanks',
        sentAt: central(11, 28, 11, 1),
        replyToId: blocked.id,
      );
      await world.open(tester, id);
      expect(
        shownIn(tester, id).any((message) => message.id == old.id),
        isFalse,
      );

      final quote = await quoteOf(tester, toOld);
      expect(quote, ChatQuoteShown(old));
      expect(await quoteOf(tester, toBlocked), const ChatQuoteHidden());
      // Each once; the thread now shows both quotes, newest built first.
      expect(world.chat.messageLookups, unorderedEquals([old.id, blocked.id]));
    });
  });
}
