// Two bubble layout fixes found in the store screenshots (Dec 6):
// - your own short message sits against the right edge, as MvpChat draws
//   it, not centred: the thread's margins centre a row narrower than the
//   content width, so the own row must hold the end edge itself;
// - a message that wraps ends as close to its words as a one-line one,
//   not at the bubble's widest allowed width.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat/chat_friend_message.dart';

import 'chat_test_kit.dart';

Rect bubbleRectOf(WidgetTester tester, String text) => tester.getRect(
  find
      .ancestor(
        of: inChat(find.text(text)),
        matching: find.byType(DecoratedBox),
      )
      .first,
);

void main() {
  testWidgets('a short message of yours ends at the right margin', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.say(id, jordan, 'Always.', noonInCentral);
    world.say(id, sam, 'Ice?', noonInCentral.add(const Duration(minutes: 1)));
    await world.open(tester, id);

    final width = tester.getSize(find.byType(MaterialApp)).width;
    final friendLeft = tester.getRect(find.byType(ChatFriendMessage)).left;
    final own = bubbleRectOf(tester, 'Ice?');

    // The same margin on the right as the friend's row has on the left.
    expect(width - own.right, moreOrLessEquals(friendLeft, epsilon: 0.5));
    expect(own.center.dx, greaterThan(width * 0.75));
  });

  testWidgets('a wrapped message\'s bubble ends at its longest line', (
    tester,
  ) async {
    // Eleven-letter words, so a line break leaves room at the end.
    const long =
        'Thanksgiving celebration happening tomorrow afternoon '
        'everybody remembers plenty leftovers';
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.say(id, jordan, long, noonInCentral);
    await world.open(tester, id);

    final text = inChat(find.text(long));
    final paragraph = tester.renderObject<RenderParagraph>(text);
    final boxes = paragraph.getBoxesForSelection(
      const TextSelection(baseOffset: 0, extentOffset: long.length),
    );
    expect(
      boxes.map((b) => b.top).toSet().length,
      greaterThan(1),
      reason: 'the message must wrap',
    );

    // The longest line's right edge; a selection box also takes in the
    // space a line breaks at, so this is at most one space wider.
    final ink = boxes.map((b) => b.right).reduce((a, b) => a > b ? a : b);
    final bubble = bubbleRectOf(tester, long);

    // The bubble hugs the longest line: its side padding after the words,
    // as on a one-line message, not the leftover width up to its limit.
    expect(paragraph.size.width, lessThanOrEqualTo(ink));
    expect(bubble.width, lessThanOrEqualTo(ink + 2 * AppSpacing.space3));
  });
}
