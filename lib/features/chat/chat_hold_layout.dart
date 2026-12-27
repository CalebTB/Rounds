import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';

/// The pieces of the hold menu, as `ChatHoldLayout` places them. The hint
/// is there only after a letter was typed where an emoji was wanted
/// (V2EmojiLetters).
enum ChatHoldPiece { reactions, message, actions, hint }

/// Places the hold menu where the held message sits in the thread: the
/// message lifts in place, the reactions sit [gap] above it and the
/// actions [gap] below. Near the top or bottom of the screen the three
/// move together only as far as they must to fit.
///
/// [messageTop] is the message's top in this layout's own space. A
/// message too tall for the room left between the reactions and the
/// actions gets only that room, and scrolls inside it.
///
/// While an emoji is picked (limits-1, Motion 74) the phone's keyboard or
/// the picker takes [keep] of the bottom, and the message and its row
/// lift only as far as they must to stay clear of it: never back down,
/// though the actions have faded away by then. The line about letters
/// holds room under the message as it comes in ([hinted], from 0 to 1).
class ChatHoldLayout extends MultiChildLayoutDelegate {
  ChatHoldLayout({
    required this.messageTop,
    required this.gap,
    required this.end,
    this.keep = 0,
    this.hinted = 0,
  });

  final double messageTop;
  final double gap;

  /// Whether the pieces sit at the end side, as your own messages do.
  final bool end;

  /// The room at the bottom to stay clear of.
  final double keep;
  final double hinted;

  @override
  void performLayout(Size size) {
    final loose = BoxConstraints.loose(size);
    final reactions = layoutChild(ChatHoldPiece.reactions, loose);
    final open = math.max(0.0, size.height - reactions.height - gap * 2);
    // The actions scroll when taller than the room, keeping a row of the
    // message in sight (the plan group makes them long at the largest
    // text, Chat piece 4).
    final actions = layoutChild(
      ChatHoldPiece.actions,
      BoxConstraints(
        maxWidth: size.width,
        maxHeight: math.max(0.0, open - AppSizes.rowMin),
      ),
    );
    final hint = hasChild(ChatHoldPiece.hint)
        ? layoutChild(ChatHoldPiece.hint, loose)
        : Size.zero;
    // Over the keyboard, with the line about letters between the two.
    final floor = size.height - keep - (hint.height + gap) * hinted;
    final room = math.max(
      0.0,
      math.min(open - actions.height, floor - reactions.height - gap),
    );
    final message = layoutChild(
      ChatHoldPiece.message,
      BoxConstraints(maxWidth: size.width, maxHeight: room),
    );
    final highest = reactions.height + gap;
    final lowest = math.min(
      size.height - actions.height - gap - message.height,
      floor - message.height,
    );
    final top = math.max(highest, math.min(messageTop, lowest));
    double x(Size piece) => end ? size.width - piece.width : 0;
    positionChild(
      ChatHoldPiece.reactions,
      Offset(x(reactions), top - gap - reactions.height),
    );
    positionChild(ChatHoldPiece.message, Offset(x(message), top));
    final below = Offset(0, top + message.height + gap);
    positionChild(ChatHoldPiece.actions, below.translate(x(actions), 0));
    if (hasChild(ChatHoldPiece.hint)) {
      positionChild(ChatHoldPiece.hint, below.translate(x(hint), 0));
    }
  }

  @override
  bool shouldRelayout(ChatHoldLayout oldDelegate) =>
      oldDelegate.messageTop != messageTop ||
      oldDelegate.gap != gap ||
      oldDelegate.end != end ||
      oldDelegate.keep != keep ||
      oldDelegate.hinted != hinted;
}
