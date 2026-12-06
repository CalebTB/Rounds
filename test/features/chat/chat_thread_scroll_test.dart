// The thread's two lists and its older pages (Sprint 14.5's design check):
// a row rises in once (Motion 21), even when the rows that came in while
// reading further up join the rest; and an older page that fails to read
// is tried once a scroll, not on every frame of one.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat/chat_arrival.dart';
import 'package:rounds/features/chat/chat_repository.dart';

import 'chat_test_kit.dart';
import 'chat_thread_kit.dart';

/// How clear [text]'s row is, as its arrival shows it.
double opacityOf(WidgetTester tester, String text) => tester
    .widget<Opacity>(
      find
          .descendant(
            of: inChat(
              find.ancestor(
                of: find.text(text),
                matching: find.byType(ChatArrival),
              ),
            ),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

void main() {
  testWidgets('a row that rose in while reading further up doesn\'t rise '
      'again when the next one comes at the newest', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    for (var i = 0; i < 30; i++) {
      world.say(
        id,
        jordan,
        'Message $i',
        central(11, 28, 9 + i ~/ 10, i % 10 * 6),
      );
    }
    await world.open(tester, id);
    await tester.drag(chatThread, const Offset(0, 300));
    await tester.pumpAndSettle();

    world.say(id, riley, 'Something new', central(11, 28, 12));
    world.chat.announce(id);
    await tester.pumpAndSettle();
    final position = threadPosition(tester);
    position.jumpTo(position.minScrollExtent);
    await tester.pumpAndSettle();
    expect(opacityOf(tester, 'Something new'), 1);

    world.say(id, jordan, 'And another', central(11, 28, 12, 1));
    world.chat.announce(id);
    for (var frame = 0; frame < 12; frame++) {
      await tester.pump(AppDurations.durationFast ~/ 10);
      expect(inChat(find.text('Something new')), findsOneWidget);
      expect(opacityOf(tester, 'Something new'), 1);
    }
    await tester.pumpAndSettle();
    expect(inChat(find.text('And another')).hitTestable(), findsOneWidget);
  });

  testWidgets('an older page that fails is tried once a scroll, and again '
      'on the next', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    for (var i = 0; i < chatPageSize + 50; i++) {
      world.say(id, jordan, 'Message $i', central(11, 27, i ~/ 60, i % 60));
    }
    await world.open(tester, id);
    expect(world.chat.pages, hasLength(1));

    world.chat.messagesFailure = const ChatFailure(ChatFailureKind.offline);
    final position = threadPosition(tester);
    position.jumpTo(position.maxScrollExtent - position.viewportDimension / 2);
    await tester.pumpAndSettle();
    expect(world.chat.pages, hasLength(2));

    // One drag near the top, many frames of it: one more try.
    final drag = await tester.startGesture(tester.getCenter(chatThread));
    for (var step = 0; step < 8; step++) {
      await drag.moveBy(const Offset(0, 20));
      await tester.pump();
    }
    expect(world.chat.pages, hasLength(3));
    await drag.up();
    await tester.pumpAndSettle();

    // Back online, the next scroll reads it.
    world.chat.messagesFailure = null;
    await tester.drag(chatThread, const Offset(0, 40));
    await tester.pumpAndSettle();
    expect(world.chat.pages.length, greaterThanOrEqualTo(4));
    final oldest = inChat(find.text('Message 0'));
    await buildInThread(tester, oldest);
    expect(oldest, findsOneWidget);
  });
}
