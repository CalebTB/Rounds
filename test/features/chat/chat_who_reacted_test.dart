// Chat piece 1, Done when 5: tapping a badge opens Who reacted, the people
// listed under their reaction, you first with "Tap to take back"; tapping
// your row takes yours back; a filter shows one reaction's people; a
// blocked person's reactions never reach the phone, so they are never
// listed or counted (V2ChatWhoReacted).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/features/chat/chat_message.dart';

import '../../support/app_harness.dart' show strings;
import 'chat_hold_kit.dart';
import 'chat_test_kit.dart';

Finder get sheet => find.byType(AppSheetPanel);

/// The names down Who reacted's list, top to bottom.
List<String> names(WidgetTester tester) => [
  for (final row in tester.widgetList<AppListRow>(
    find.descendant(of: sheet, matching: find.byType(AppListRow)),
  ))
    row.title,
];

/// The filter whose words are [words].
Finder filter(String label) =>
    find.descendant(of: sheet, matching: find.bySemanticsLabel(label));

void main() {
  /// Jordan's message with Like from Sam, Jordan, Riley, and Love from
  /// Alex, as V2ChatWhoReacted has it.
  Future<HoldWorld> opened(WidgetTester tester) async {
    final hold = HoldWorld();
    hold.world.chat
      ..addReaction(hold.friends.id, riley.id, ChatReaction.like)
      ..addReaction(hold.friends.id, alex.id, ChatReaction.love)
      ..addReaction(hold.friends.id, jordan.id, ChatReaction.like)
      ..addReaction(hold.friends.id, sam.id, ChatReaction.like);
    await hold.open(tester);
    await tester.tap(badgeOf(friendsWords, ChatReaction.love));
    await tester.pumpAndSettle();
    return hold;
  }

  testWidgets('tapping a badge lists everyone, you first, then by '
      'reaction in the order given, oldest first', (tester) async {
    await opened(tester);

    expect(find.text(strings.chatWhoReactedTitle), findsOneWidget);
    expect(
      find.text(strings.chatWhoReactedOn('Jordan', friendsWords)),
      findsOneWidget,
    );
    expect(find.text(strings.chatWhoReactedAll(4)), findsOneWidget);
    expect(names(tester), [strings.chatYou, 'Riley', 'Jordan', 'Alex']);
    expect(find.text(strings.chatWhoReactedTakeBack), findsOneWidget);
    expect(
      filter(strings.chatReactionBadgeLabel(strings.chatReactionLike, 3)),
      findsOneWidget,
    );
    expect(
      filter(strings.chatReactionBadgeLabel(strings.chatReactionLove, 1)),
      findsOneWidget,
    );
  });

  testWidgets('a filter shows one reaction\'s people, and All everyone', (
    tester,
  ) async {
    await opened(tester);

    await tester.tap(
      filter(strings.chatReactionBadgeLabel(strings.chatReactionLove, 1)),
    );
    await tester.pumpAndSettle();
    expect(names(tester), ['Alex']);

    await tester.tap(filter(strings.chatWhoReactedAllLabel(4)));
    await tester.pumpAndSettle();
    expect(names(tester), hasLength(4));
  });

  testWidgets('tapping your row takes yours back', (tester) async {
    final hold = await opened(tester);

    await tester.tap(find.text(strings.chatYou));
    await tester.pumpAndSettle();

    expect(hold.world.chat.reacts, [
      (messageId: hold.friends.id, reaction: null),
    ]);
    expect(names(tester), ['Riley', 'Jordan', 'Alex']);
    expect(find.text(strings.chatWhoReactedAll(3)), findsOneWidget);
    expect(badgeCount(tester, friendsWords, ChatReaction.like), '2');
  });

  testWidgets('with only yours, taking it back closes the sheet', (
    tester,
  ) async {
    final hold = HoldWorld();
    await hold.open(tester);
    await doubleTap(tester, ownWords);
    await tester.tap(badgeOf(ownWords, ChatReaction.like));
    await tester.pumpAndSettle();

    expect(find.text(strings.chatWhoReactedOnYours(ownWords)), findsOneWidget);
    expect(find.text(strings.chatWhoReactedAll(1)), findsNothing);
    expect(names(tester), [strings.chatYou]);

    await tester.tap(find.text(strings.chatYou));
    await tester.pumpAndSettle();

    expect(sheet, findsNothing);
    expect(badgeOf(ownWords, ChatReaction.like), findsNothing);
  });

  testWidgets('a blocked person\'s reaction is never listed or counted', (
    tester,
  ) async {
    // The server never gives a blocked person's reactions, so the phone
    // only ever has the others: Riley's alone here, with Casey blocked.
    final hold = HoldWorld();
    hold.world.chat.addReaction(hold.friends.id, riley.id, ChatReaction.wow);
    await hold.open(tester);

    expect(badgeCount(tester, friendsWords, ChatReaction.wow), isNull);
    await tester.tap(badgeOf(friendsWords, ChatReaction.wow));
    await tester.pumpAndSettle();
    expect(names(tester), ['Riley']);
  });
}
