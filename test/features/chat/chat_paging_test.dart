// The chat reads a page at a time (Sprint 14.5's Done when: "a thread of
// 1,500 messages opens on the newest, scrolling up loads the rest, none is
// dropped or duplicated"). The fake repository pages as the server's
// keyset does; messages sharing one moment sit across the page seams.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/chat/chat_arrival.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_pages.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/chat/chat_thread_controller.dart';

import 'chat_test_kit.dart';
import 'chat_thread_kit.dart';

/// The id of the [i]th message, in the server's order.
String idOf(int i) => 'm${i.toString().padLeft(4, '0')}';

/// Fills [eventId]'s chat with [count] messages, every tenth Sam's, two
/// minutes apart,
/// except that the ten either side of every hundredth from the newest
/// share one moment, so each page seam falls inside such a run.
List<ChatMessage> fill(ChatWorld world, String eventId, int count) {
  final start = central(11, 26, 0);
  final shared = <int, DateTime>{};
  return [
    for (var i = 0; i < count; i++)
      world.say(
        eventId,
        i % 10 == 0 ? sam : (i.isEven ? jordan : riley),
        'Message ${idOf(i)}',
        _momentOf(i, count, start, shared),
        id: idOf(i),
      ),
  ];
}

DateTime _momentOf(int i, int count, DateTime start, Map<int, DateTime> at) {
  final fromNewest = count - i;
  final seam = ((fromNewest + 5) ~/ chatPageSize) * chatPageSize;
  if (seam > 0 && (fromNewest - seam).abs() <= 5) {
    return at.putIfAbsent(seam, () => start.add(Duration(minutes: 2 * i)));
  }
  return start.add(Duration(minutes: 2 * i));
}

List<ChatMessage> shownIn(WidgetTester tester, String eventId) =>
    ProviderScope.containerOf(
      tester.element(find.byType(ChatScreen)),
    ).read(chatThreadProvider(ChatRoom.event(eventId))).thread!.messages;

ChatMessage message(int i, {int? minute}) => ChatMessage(
  id: idOf(i),
  room: ChatRoom.event('e1'),
  authorId: 'jordan',
  kind: ChatMessageKind.text,
  body: 'Message $i',
  clientId: 'c$i',
  sentAt: DateTime.utc(2026, 11, 28, 17, minute ?? i),
);

void main() {
  group('pages meet', () {
    test('the order is by moment, then by id', () {
      expect(compareChatOrder(message(1), message(2)), lessThan(0));
      expect(
        compareChatOrder(message(2, minute: 5), message(1, minute: 5)),
        greaterThan(0),
      );
    });

    test('a newest page read again replaces its own stretch and keeps the '
        'older pages', () {
      final shown = [for (var i = 0; i < 6; i++) message(i)];
      // 3 was deleted, 6 came; the page starts at 2.
      final page = [message(2), message(4), message(5), message(6)];
      final merged = mergeNewestPage(shown, page, limit: 4);
      expect(
        [for (final m in merged) m.id],
        [
          for (final i in [0, 1, 2, 4, 5, 6]) idOf(i),
        ],
      );
    });

    test('a newest page that starts inside a moment shared across the seam '
        'loses and doubles nothing', () {
      final shown = [for (var i = 0; i < 6; i++) message(i, minute: 1)];
      final page = [message(3, minute: 1), message(4, minute: 1)];
      final merged = mergeNewestPage(shown, [...page, message(6)], limit: 3);
      expect(
        [for (final m in merged) m.id],
        [
          for (final i in [0, 1, 2, 3, 4, 6]) idOf(i),
        ],
      );
    });

    test('a short newest page is the whole chat', () {
      final shown = [for (var i = 0; i < 6; i++) message(i)];
      final merged = mergeNewestPage(shown, [message(5)], limit: 4);
      expect([for (final m in merged) m.id], [idOf(5)]);
    });

    test('a newest page that starts after everything shown shows alone, '
        'since messages may lie between', () {
      final shown = [message(0), message(1)];
      final page = [message(5), message(6)];
      expect(mergeNewestPage(shown, page, limit: 2), page);
    });

    test('an older page goes in front, once', () {
      final shown = [message(3, minute: 1), message(4, minute: 1)];
      final older = [message(1, minute: 1), message(2, minute: 1)];
      final merged = prependOlderPage([...older, shown.first], shown);
      expect(
        [for (final m in merged) m.id],
        [
          for (final i in [1, 2, 3, 4]) idOf(i),
        ],
      );
    });
  });

  testWidgets('a thread of 1,500 messages opens on the newest, scrolling up '
      'loads the rest, and none is dropped or duplicated', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    final all = fill(world, id, 1500);
    await world.open(tester, id);

    // The newest page, the newest message in view, rows built only near it.
    expect(world.chat.pages, hasLength(1));
    expect(world.chat.pages.single.before, isNull);
    expect(shownIn(tester, id), hasLength(chatPageSize));
    expect(
      inChat(find.text('Message ${idOf(1499)}')).hitTestable(),
      findsOneWidget,
    );
    expect(
      inChat(find.byType(ChatArrival)).evaluate().length,
      lessThan(chatPageSize ~/ 2),
    );

    // About a screen from the top, the page before is already asked for,
    // and comes in above without moving what shows.
    final position = threadPosition(tester);
    world.chat.messagesHold = Completer<void>();
    position.jumpTo(position.maxScrollExtent - position.viewportDimension / 2);
    await tester.pump();
    expect(world.chat.pages, hasLength(2));
    final showing = inChat(find.textContaining('Message m')).hitTestable();
    final words = tester.widget<Text>(showing.first).data!;
    final before = tester.getTopLeft(inChat(find.text(words))).dy;
    world.chat.messagesHold!.complete();
    world.chat.messagesHold = null;
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(inChat(find.text(words))).dy, before);
    expect(world.chat.pages, hasLength(2));
    expect(world.chat.pages.last.before?.id, idOf(1400));
    expect(shownIn(tester, id), hasLength(2 * chatPageSize));

    for (var i = 0; i < 40 && shownIn(tester, id).length < all.length; i++) {
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
    }

    final shown = shownIn(tester, id);
    expect([for (final m in shown) m.id], [for (final m in all) m.id]);
    expect({for (final m in shown) m.id}, hasLength(all.length));
    // A page each, then one more read finds nothing older, and the reads
    // stop there.
    expect(world.chat.pages, hasLength(all.length ~/ chatPageSize));
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(world.chat.pages, hasLength(all.length ~/ chatPageSize + 1));
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(world.chat.pages, hasLength(all.length ~/ chatPageSize + 1));
    expect(shownIn(tester, id), hasLength(all.length));
    expect(inChat(find.text('Message ${idOf(0)}')), findsOneWidget);
  });

  testWidgets('a change read again keeps the older pages, and a delete in '
      'the newest page shows', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    final all = fill(world, id, 250);
    await world.open(tester, id);
    final position = threadPosition(tester);
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(shownIn(tester, id), hasLength(2 * chatPageSize));

    await world.chat.delete(all[200].room, all[200].id);
    world.say(id, riley, 'Leaving now.', central(11, 28, 11, 30), id: 'z1');
    world.chat.announce(id);
    await tester.pumpAndSettle();

    final shown = [for (final m in shownIn(tester, id)) m.id];
    expect(shown, [
      for (final m in all.sublist(50))
        if (m.id != all[200].id) m.id,
      'z1',
    ]);
  });
}
