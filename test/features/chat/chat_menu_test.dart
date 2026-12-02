// The menu on a chat message (MvpChatMenu, MvpChatMenuOwn; Sprint 9): a
// tap or a long press opens the phone's own small menu above it, with
// Copy, plus Report on a friend's message or Delete on your own. It closes
// on a tap outside, a scroll, and another screen. Delete and Report ask
// first (MvpChatDelete, MvpChatReport), then make the call; a failure
// says so with Retry.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_message_menu.dart';
import 'package:rounds/features/chat/chat_repository.dart';

import 'chat_menu_kit.dart';

void main() {
  group('the menu', () {
    for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
      final on = 'on ${platform.name}';

      testWidgets('a friend\'s message has Copy and Report, in the phone\'s '
          'own menu above it, $on', (tester) async {
        final world = MenuWorld();
        await world.pump(tester, platform: platform);
        expect(phoneMenu, findsNothing);

        await openMenu(tester, friendsWords);
        expect(phoneMenu, findsOneWidget);
        expect(menuItem(strings.chatCopy), findsOneWidget);
        expect(menuItem(strings.chatReport), findsOneWidget);
        expect(menuItem(strings.chatDelete), findsNothing);
        // Just above the bubble.
        expect(
          tester.getRect(menuItem(strings.chatCopy)).bottom,
          lessThanOrEqualTo(tester.getRect(bubbleOf(friendsWords)).top),
        );
        expect(find.bySemanticsLabel(strings.chatMenuLabel), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('your own message has Copy and Delete, $on', (tester) async {
        final world = MenuWorld();
        await world.pump(tester, platform: platform);

        await openMenu(tester, ownWords);
        expect(menuItem(strings.chatCopy), findsOneWidget);
        expect(menuItem(strings.chatDelete), findsOneWidget);
        expect(menuItem(strings.chatReport), findsNothing);
      });
    }

    testWidgets('a long press opens it as a tap does', (tester) async {
      final world = MenuWorld();
      await world.pump(tester);

      await tester.longPress(bubbleOf(friendsWords));
      await tester.pumpAndSettle();
      expect(menuItem(strings.chatReport), findsOneWidget);
    });

    testWidgets('the bubble knows while its menu shows, for its tint', (
      tester,
    ) async {
      final world = MenuWorld();
      await world.pump(tester);
      bool shown(String words) => ChatMessageMenu.isShownOf(
        tester.element(
          find.byKey(
            ValueKey(words == ownWords ? world.own.id : world.friends.id),
          ),
        ),
      );

      expect(shown(friendsWords), isFalse);
      await openMenu(tester, friendsWords);
      expect(shown(friendsWords), isTrue);
      expect(shown(ownWords), isFalse);
    });

    testWidgets('a tap outside closes it, and a tap on the bubble again', (
      tester,
    ) async {
      final world = MenuWorld();
      await world.pump(tester);

      await openMenu(tester, friendsWords);
      await tester.tapAt(const Offset(1, 1));
      await tester.pumpAndSettle();
      expect(phoneMenu, findsNothing);

      await openMenu(tester, friendsWords);
      await openMenu(tester, friendsWords);
      expect(phoneMenu, findsNothing);
    });

    testWidgets('another bubble\'s tap moves it there', (tester) async {
      final world = MenuWorld();
      await world.pump(tester);

      await openMenu(tester, friendsWords);
      await openMenu(tester, ownWords);
      expect(phoneMenu, findsOneWidget);
      expect(menuItem(strings.chatDelete), findsOneWidget);
      expect(menuItem(strings.chatReport), findsNothing);
    });

    testWidgets('a scroll closes it', (tester) async {
      final world = MenuWorld();
      await world.pump(tester);

      await openMenu(tester, friendsWords);
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
      scroll.position.jumpTo(scroll.position.pixels + 40);
      await tester.pumpAndSettle();
      expect(phoneMenu, findsNothing);
    });

    testWidgets('another screen over the chat closes it', (tester) async {
      final world = MenuWorld();
      await world.pump(tester);

      await openMenu(tester, friendsWords);
      final navigator = Navigator.of(tester.element(bubbleOf(friendsWords)));
      navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
      await tester.pumpAndSettle();
      expect(phoneMenu, findsNothing);
    });

    testWidgets('Copy puts the words on the phone\'s clipboard, says so and '
        'closes the menu', (tester) async {
      final clipboard = PhoneClipboard(tester);
      final world = MenuWorld();
      await world.pump(tester);

      await openMenu(tester, friendsWords);
      await tester.tap(menuItem(strings.chatCopy));
      await tester.pump();
      await tester.pump(AppDurations.durationBase);
      expect(clipboard.copied, [friendsWords]);
      expect(phoneMenu, findsNothing);
      expect(find.text(strings.chatCopied), findsOneWidget);
      await tester.pumpAndSettle();

      await openMenu(tester, ownWords);
      await tester.tap(menuItem(strings.chatCopy));
      await tester.pump();
      expect(clipboard.copied, [friendsWords, ownWords]);
      // Copy changes nothing on the server.
      expect(world.chat.deletes, isEmpty);
      expect(world.chat.reports, isEmpty);
    });
  });

  group('Delete', () {
    Future<MenuWorld> asked(WidgetTester tester) async {
      final world = MenuWorld();
      await world.pump(tester);
      await openMenu(tester, ownWords);
      await tester.tap(menuItem(strings.chatDelete));
      await tester.pumpAndSettle();
      return world;
    }

    testWidgets('asks first, as MvpChatDelete draws it, with the close '
        'button', (tester) async {
      final world = await asked(tester);
      expect(phoneMenu, findsNothing);
      expect(find.text(strings.chatDeleteTitle), findsOneWidget);
      expect(find.text(strings.chatDeleteMessage), findsOneWidget);
      final confirm = tester.widget<AppButton>(
        sheetButton(strings.chatDeleteConfirm),
      );
      expect(confirm.tone, AppButtonTone.danger);
      final cancel = tester.widget<AppButton>(
        sheetButton(strings.chatSheetCancel),
      );
      expect(cancel.tone, AppButtonTone.ghost);
      expect(find.bySemanticsLabel(strings.sheetClose), findsOneWidget);
      expect(world.chat.deletes, isEmpty);
    });

    testWidgets('Delete message deletes it for everyone and tells the '
        'thread', (tester) async {
      final world = await asked(tester);
      await tester.tap(sheetButton(strings.chatDeleteConfirm));
      await tester.pumpAndSettle();

      expect(find.text(strings.chatDeleteTitle), findsNothing);
      expect(world.chat.deletes, [world.own.id]);
      expect(world.chat.messagesIn(eventId), [world.friends]);
      expect(world.deleted, [world.own.id]);
      expect(find.text(strings.chatDeleteFailed), findsNothing);
    });

    for (final (way, close) in <(String, Future<void> Function(WidgetTester))>[
      ('Cancel', (tester) => tester.tap(sheetButton(strings.chatSheetCancel))),
      (
        'the close button',
        (tester) => tester.tap(find.bySemanticsLabel(strings.sheetClose)),
      ),
    ]) {
      testWidgets('$way changes nothing', (tester) async {
        final world = await asked(tester);
        await close(tester);
        await tester.pumpAndSettle();

        expect(find.text(strings.chatDeleteTitle), findsNothing);
        expect(world.chat.deletes, isEmpty);
        expect(world.deleted, isEmpty);
        expect(world.chat.messagesIn(eventId), hasLength(2));
      });
    }

    testWidgets('one that doesn\'t go through says so; Retry deletes again '
        'without asking twice', (tester) async {
      final world = await asked(tester);
      world.chat.deleteFailure = const ChatFailure(ChatFailureKind.offline);
      await tester.tap(sheetButton(strings.chatDeleteConfirm));
      await tester.pumpAndSettle();

      expect(find.text(strings.chatDeleteFailed), findsOneWidget);
      expect(world.deleted, isEmpty);

      world.chat.deleteFailure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(find.text(strings.chatDeleteTitle), findsNothing);
      expect(world.chat.deletes, [world.own.id, world.own.id]);
      expect(world.deleted, [world.own.id]);
    });

    testWidgets('a message already gone counts as deleted', (tester) async {
      final world = await asked(tester);
      world.chat.deleteFailure = const ChatFailure(ChatFailureKind.notFound);
      await tester.tap(sheetButton(strings.chatDeleteConfirm));
      await tester.pumpAndSettle();

      expect(world.deleted, [world.own.id]);
      expect(find.text(strings.chatDeleteFailed), findsNothing);
      expect(find.text(strings.chatMessageGone), findsNothing);
    });
  });

  group('Report', () {
    Future<MenuWorld> asked(WidgetTester tester) async {
      final world = MenuWorld();
      await world.pump(tester);
      await openMenu(tester, friendsWords);
      await tester.tap(menuItem(strings.chatReport));
      await tester.pumpAndSettle();
      return world;
    }

    testWidgets('asks first, naming the sender, as MvpChatReport draws it', (
      tester,
    ) async {
      final world = await asked(tester);
      expect(find.text(strings.chatReportTitle), findsOneWidget);
      expect(
        find.text(strings.chatReportMessage(AppConfig.appName, 'Jordan')),
        findsOneWidget,
      );
      final confirm = tester.widget<AppButton>(
        sheetButton(strings.chatReportConfirm),
      );
      expect(confirm.tone, AppButtonTone.primary);
      expect(find.bySemanticsLabel(strings.sheetClose), findsOneWidget);
      expect(world.chat.reports, isEmpty);
    });

    testWidgets('Report message reports it and tells the thread', (
      tester,
    ) async {
      final world = await asked(tester);
      await tester.tap(sheetButton(strings.chatReportConfirm));
      await tester.pumpAndSettle();

      expect(world.chat.reports, [world.friends.id]);
      expect(world.chat.reported, {world.friends.id});
      expect(world.reported, [world.friends.id]);
      expect(world.deleted, isEmpty);
      // The message stays on the server for everyone else.
      expect(world.chat.messagesIn(eventId), hasLength(2));
    });

    testWidgets('Cancel changes nothing', (tester) async {
      final world = await asked(tester);
      await tester.tap(sheetButton(strings.chatSheetCancel));
      await tester.pumpAndSettle();

      expect(find.text(strings.chatReportTitle), findsNothing);
      expect(world.chat.reports, isEmpty);
      expect(world.reported, isEmpty);
    });

    testWidgets('one that doesn\'t go through says so; Retry reports again '
        'without asking twice', (tester) async {
      final world = await asked(tester);
      world.chat.reportFailure = const ChatFailure(ChatFailureKind.offline);
      await tester.tap(sheetButton(strings.chatReportConfirm));
      await tester.pumpAndSettle();

      expect(find.text(strings.chatReportFailed), findsOneWidget);
      expect(world.reported, isEmpty);

      world.chat.reportFailure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(find.text(strings.chatReportTitle), findsNothing);
      expect(world.chat.reports, [world.friends.id, world.friends.id]);
      expect(world.reported, [world.friends.id]);
    });

    testWidgets('a message that is gone says so, and the thread reads '
        'again', (tester) async {
      final world = await asked(tester);
      world.chat.reportFailure = const ChatFailure(ChatFailureKind.notFound);
      await tester.tap(sheetButton(strings.chatReportConfirm));
      await tester.pumpAndSettle();

      expect(find.text(strings.chatMessageGone), findsOneWidget);
      expect(world.reported, isEmpty);
      expect(world.deleted, [world.friends.id]);
    });
  });
}
