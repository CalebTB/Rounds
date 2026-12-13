// Chat piece 1, Done when 1: holding a friend's message shows the six
// reactions above and Reply, Copy and Report below; holding your own shows
// Delete in place of Report. A grey line and a kind this build can't show
// have no hold menu. The menu opens with a medium haptic and closes on a
// tap outside it; Copy, Delete and Report work as the phone's menu did
// (MvpChatDelete, MvpChatReport).
import 'package:flutter/gestures.dart' show kDoubleTapMinTime;
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat/chat_hold_menu.dart';
import 'package:rounds/features/chat/chat_marks.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_reaction_row.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart' show strings;
import 'chat_hold_kit.dart';
import 'chat_test_kit.dart';

void main() {
  testWidgets('a friend\'s message: the six reactions, then Reply, Copy and '
      'Report, with a medium haptic', (tester) async {
    final hold = HoldWorld();
    await hold.open(tester);
    final phone = PhoneChannel(tester);

    await holdOn(tester, friendsWords);

    expect(holdMenu, findsOneWidget);
    expect(phone.haptics, ['HapticFeedbackType.mediumImpact']);
    for (final reaction in ChatReaction.values) {
      expect(reactionButton(reaction), findsOneWidget);
    }
    for (final label in [strings.chatReply, strings.chatCopy]) {
      expect(holdItem(label), findsOneWidget);
    }
    expect(holdItem(strings.chatReport), findsOneWidget);
    expect(holdItem(strings.chatDelete), findsNothing);
    // The row sits above the lifted message, the actions below it.
    final lifted = find.descendant(
      of: holdMenu,
      matching: find.text(friendsWords),
    );
    expect(
      tester.getBottomLeft(find.byType(ChatReactionRow)).dy,
      lessThan(tester.getTopLeft(lifted).dy),
    );
    expect(
      tester.getTopLeft(holdItem(strings.chatReply)).dy,
      greaterThan(tester.getBottomLeft(lifted).dy),
    );
  });

  testWidgets('your own message: Delete in place of Report', (tester) async {
    final hold = HoldWorld();
    await hold.open(tester);

    await holdOn(tester, ownWords);

    expect(holdItem(strings.chatReply), findsOneWidget);
    expect(holdItem(strings.chatCopy), findsOneWidget);
    expect(holdItem(strings.chatDelete), findsOneWidget);
    expect(holdItem(strings.chatReport), findsNothing);
  });

  testWidgets('a tap outside closes it, changing nothing', (tester) async {
    final hold = HoldWorld();
    await hold.open(tester);
    await holdOn(tester, friendsWords);

    await tester.tapAt(const Offset(1, 1));
    await tester.pumpAndSettle();

    expect(holdMenu, findsNothing);
    expect(hold.world.chat.reacts, isEmpty);
  });

  testWidgets('a single tap opens nothing', (tester) async {
    final hold = HoldWorld();
    await hold.open(tester);

    await tester.tap(bubbleOf(friendsWords));
    await tester.pumpAndSettle();

    expect(holdMenu, findsNothing);
  });

  testWidgets('a grey line and a kind this build can\'t show have no hold '
      'menu', (tester) async {
    final hold = HoldWorld();
    hold.world.chat.addLine(
      hold.id,
      ChatLineEdited(
        actorId: jordan.id,
        actorName: 'Jordan',
        time: true,
        place: false,
        start: StartsAt(central(11, 28, 17)),
      ),
      sentAt: central(11, 28, 11, 50),
    );
    hold.world.chat.addMessage(
      ChatMessage.fromRow({
        'id': 'card-1',
        'event_id': hold.id,
        'user_id': jordan.id,
        'kind': 'poll',
        'body': '',
        'client_id': 'card-client',
        'data': {'question': 'Pie or cake?'},
        'created_at': central(11, 28, 11, 55).toUtc().toIso8601String(),
      }),
    );
    await hold.open(tester);

    final lines = inChat(find.byType(ChatLineMark));
    expect(lines, findsNWidgets(2));
    expect(
      find.descendant(
        of: lines,
        matching: find.text(strings.chatUnknownKind(AppConfig.appName)),
      ),
      findsOneWidget,
    );
    for (final line in lines.evaluate().toList()) {
      final mark = find.byElementPredicate((element) => element == line);
      await tester.longPress(mark);
      await tester.pumpAndSettle();
      expect(holdMenu, findsNothing);
      await tester.tap(mark);
      await tester.pump(kDoubleTapMinTime);
      await tester.tap(mark);
      await tester.pumpAndSettle();
    }
    expect(hold.world.chat.reacts, isEmpty);
  });

  testWidgets('Reply closes the menu, sending nothing yet', (tester) async {
    final hold = HoldWorld();
    await hold.open(tester);
    await holdOn(tester, friendsWords);

    await tester.tap(holdItem(strings.chatReply));
    await tester.pumpAndSettle();

    expect(holdMenu, findsNothing);
    expect(hold.world.chat.reacts, isEmpty);
  });

  testWidgets('Copy puts the words on the phone\'s clipboard and says so', (
    tester,
  ) async {
    final hold = HoldWorld();
    await hold.open(tester);
    final phone = PhoneChannel(tester);
    await holdOn(tester, friendsWords);

    await tester.tap(holdItem(strings.chatCopy));
    await tester.pump();
    await tester.pump(AppDurations.durationBase);

    expect(holdMenu, findsNothing);
    expect(phone.copied, [friendsWords]);
    expect(find.text(strings.chatCopied), findsOneWidget);
    await tester.pumpAndSettle();
  });

  group('Delete', () {
    Future<HoldWorld> asked(WidgetTester tester) async {
      final hold = HoldWorld();
      await hold.open(tester);
      await holdOn(tester, ownWords);
      await tester.tap(holdItem(strings.chatDelete));
      await tester.pumpAndSettle();
      return hold;
    }

    testWidgets('asks first, as MvpChatDelete draws it', (tester) async {
      final hold = await asked(tester);
      expect(holdMenu, findsNothing);
      expect(find.text(strings.chatDeleteTitle), findsOneWidget);
      expect(find.text(strings.chatDeleteMessage), findsOneWidget);
      expect(hold.world.chat.deletes, isEmpty);
    });

    testWidgets('Delete message deletes it for everyone', (tester) async {
      final hold = await asked(tester);
      await tester.tap(sheetButton(strings.chatDeleteConfirm));
      await tester.pumpAndSettle();

      expect(hold.world.chat.deletes, [hold.own.id]);
      expect(bubbleOf(ownWords), findsNothing);
      expect(bubbleOf(friendsWords), findsOneWidget);
    });

    testWidgets('Cancel changes nothing', (tester) async {
      final hold = await asked(tester);
      await tester.tap(sheetButton(strings.chatSheetCancel));
      await tester.pumpAndSettle();

      expect(hold.world.chat.deletes, isEmpty);
      expect(bubbleOf(ownWords), findsOneWidget);
    });

    testWidgets('one that doesn\'t go through says so', (tester) async {
      final hold = await asked(tester);
      hold.world.chat.deleteFailure = const ChatFailure(
        ChatFailureKind.offline,
      );
      await tester.tap(sheetButton(strings.chatDeleteConfirm));
      await tester.pumpAndSettle();

      expect(find.text(strings.chatDeleteFailed), findsOneWidget);
      expect(bubbleOf(ownWords), findsOneWidget);
    });
  });

  group('Report', () {
    Future<HoldWorld> asked(WidgetTester tester) async {
      final hold = HoldWorld();
      await hold.open(tester);
      await holdOn(tester, friendsWords);
      await tester.tap(holdItem(strings.chatReport));
      await tester.pumpAndSettle();
      return hold;
    }

    testWidgets('asks first, naming the sender, as MvpChatReport draws it', (
      tester,
    ) async {
      final hold = await asked(tester);
      expect(holdMenu, findsNothing);
      expect(find.text(strings.chatReportTitle), findsOneWidget);
      expect(
        find.text(strings.chatReportMessage(AppConfig.appName, 'Jordan')),
        findsOneWidget,
      );
      expect(hold.world.chat.reports, isEmpty);
    });

    testWidgets('Report message hides it for the reporter', (tester) async {
      final hold = await asked(tester);
      await tester.tap(sheetButton(strings.chatReportConfirm));
      await tester.pumpAndSettle();

      expect(hold.world.chat.reports, hasLength(1));
      expect(bubbleOf(friendsWords), findsNothing);
      expect(inChat(find.text(strings.chatReportedMessage)), findsOneWidget);
    });

    testWidgets('a reported message has no hold menu', (tester) async {
      await asked(tester);
      await tester.tap(sheetButton(strings.chatReportConfirm));
      await tester.pumpAndSettle();

      await tester.longPress(inChat(find.text(strings.chatReportedMessage)));
      await tester.pumpAndSettle();
      expect(find.byType(ChatHoldMenu), findsNothing);
    });
  });
}
