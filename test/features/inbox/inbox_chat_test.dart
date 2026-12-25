// The bell's chat row (MvpInbox; Sprint 9): one row per chat until it is
// read, "Priya and 2 others wrote in the Friendsgiving chat." with the
// latest sender's face and name in bold, the time it came and no button.
// Its tap opens the chat over the tab bar, not the event page.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_row.dart';
import 'package:rounds/features/inbox/inbox_screen.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import '../../support/router_path.dart';
import 'inbox_test_kit.dart';

/// Riley's row for Friendsgiving's chat, three people having written,
/// at 12:40 PM.
InboxItem chatRow({String title = 'Friendsgiving', int senders = 3}) =>
    InboxItem(
      id: 'row-chat',
      kind: PushKind.chatMessage,
      eventId: 'friendsgiving',
      actorId: riley.id,
      actorName: riley.firstName,
      title: title,
      senderCount: senders,
      createdAt: fivePmInCentral.subtract(
        const Duration(hours: 4, minutes: 20),
      ),
    );

/// The row's sentence.
RichText sentenceOf(WidgetTester tester) => tester.widget<RichText>(
  find.descendant(
    of: onInbox(find.byType(InboxRow)),
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is RichText && widget.text.toPlainText().contains('wrote'),
    ),
  ),
);

void main() {
  testWidgets('the row: Riley\'s face, "Riley and 2 others wrote in the '
      'Friendsgiving chat." with Riley in bold, the time, and no button', (
    tester,
  ) async {
    final world = InboxWorld(items: [chatRow()]);
    await world.pump(tester);
    await openInbox(tester);

    final row = onInbox(find.byType(InboxRow));
    expect(row, findsOneWidget);
    final avatar = tester.widget<AppAvatar>(
      find.descendant(of: row, matching: find.byType(AppAvatar)),
    );
    expect(avatar.name, 'Riley');
    expect(avatar.color, AvatarColor.forPerson(riley.id));
    final sentence = sentenceOf(tester);
    expect(
      sentence.text.toPlainText(),
      'Riley and 2 others wrote in the Friendsgiving chat.',
    );
    expect(
      sentence.text.toPlainText(),
      strings.inboxChatMessage(2, 'Riley', 'Friendsgiving'),
    );
    final bold = <String>[];
    sentence.text.visitChildren((span) {
      if (span is TextSpan &&
          span.style?.fontWeight == AppTextStyles.calloutStrong.fontWeight &&
          span.text != null) {
        bold.add(span.text!);
      }
      return true;
    });
    expect(bold, ['Riley']);
    expect(
      find.descendant(of: row, matching: find.text('12:40 PM')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.byType(AppButton)),
      findsNothing,
    );
  });

  testWidgets('one sender reads alone', (tester) async {
    final world = InboxWorld(items: [chatRow(senders: 1)]);
    await world.pump(tester);
    await openInbox(tester);

    expect(
      sentenceOf(tester).text.toPlainText(),
      'Riley wrote in the Friendsgiving chat.',
    );
  });

  testWidgets('a tap opens the chat over the tab bar, not the event page; '
      'back returns to the list', (tester) async {
    final world = InboxWorld(items: [chatRow()]);
    await world.pump(tester);
    await openInbox(tester);

    await tester.tap(onInbox(find.byType(InboxRow)));
    await tester.pumpAndSettle();
    expect(
      routerPath(tester),
      AppRoutes.chatOn(AppRoutes.home, 'friendsgiving'),
    );
    expect(
      tester.widget<ChatScreen>(find.byType(ChatScreen)).room,
      const ChatRoom.event('friendsgiving'),
    );
    expect(find.byType(EventScreen), findsNothing);
    expect(find.byType(AppTabBar).hitTestable(), findsNothing);

    GoRouter.of(tester.element(find.byType(ChatScreen))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsNothing);
    expect(find.byType(InboxScreen).hitTestable(), findsOneWidget);
  });

  group('sizes', () {
    setUpAll(loadRoboto);

    const longTitle =
        'Friendsgiving potluck, games and a long walk by the lake';

    for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
      for (final scale in phoneTextScales) {
        testWidgets('the chat row with the longest title: nothing is clipped '
            'on the ${phone.name} at ${scale}x text', (tester) async {
          final world = InboxWorld(items: [chatRow(title: longTitle)]);
          await world.pump(tester, phone: phone, textScale: scale);
          await openInbox(tester);

          await expectReachable(tester, onInbox(find.byType(InboxRow)));
          expectNoBrokenWords(tester, within: find.byType(InboxScreen));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
