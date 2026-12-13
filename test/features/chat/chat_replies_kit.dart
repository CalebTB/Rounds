// Helpers for chat piece 1's replies, mentions and pill tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat/chat_bubble.dart';
import 'package:rounds/features/chat/chat_reply_bar.dart';
import 'package:rounds/features/chat/chat_reply_quote.dart';

import '../../support/app_harness.dart';
import 'chat_test_kit.dart';

/// Casey, the fifth test person.
final casey = testPeople[4];

/// Casey's question and Sam's offer, as the boards have them.
const beans = 'anyone doing green beans?';
const own = 'I can. Pick you up at 4:30.';

/// How far a swipe goes: past the reply line, and short of it.
const pastLine = ChatReplyAmounts.swipeMost;
const shortOfLine = ChatReplyAmounts.swipeLine / 2;

/// The reply bar over the message box.
Finder get replyBar => inChat(find.byType(ChatReplyBar));

/// The quote in the bubble of the message reading [words].
Finder quoteIn(String words) => find.descendant(
  of: inChat(
    find.ancestor(of: find.text(words), matching: find.byType(ChatBubble)),
  ),
  matching: find.byType(ChatReplyQuote),
);

/// "Back to newest", after a jump.
Finder get backPill => inChat(find.text(strings.chatBackToNewest));

/// Swipes the message reading [words] right by [by] and lets go.
Future<void> swipe(WidgetTester tester, String words, double by) async {
  final gesture = await tester.startGesture(
    tester.getCenter(inChat(find.text(words)).first),
  );
  // Past the drag's slop first, then the swipe itself, in steps.
  await gesture.moveBy(const Offset(kDragSlopDefault + 1, 0));
  await tester.pump();
  for (var step = 0; step < 4; step++) {
    await gesture.moveBy(Offset(by / 4, 0));
    await tester.pump();
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

/// Whether the message box has the keyboard.
bool boxHasFocus(WidgetTester tester) => tester
    .widget<EditableText>(inChat(find.byType(EditableText)))
    .focusNode
    .hasFocus;

/// What is typed in the message box.
String draft(WidgetTester tester) => tester
    .widget<EditableText>(inChat(find.byType(EditableText)))
    .controller
    .text;
