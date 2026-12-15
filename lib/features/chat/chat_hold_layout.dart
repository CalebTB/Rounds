import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';

/// The pieces of the hold menu, as `ChatHoldLayout` places them.
enum ChatHoldPiece { reactions, message, actions }

/// Places the hold menu where the held message sits in the thread: the
/// message lifts in place, the reactions sit [gap] above it and the
/// actions [gap] below. Near the top or bottom of the screen the three
/// move together only as far as they must to fit.
///
/// [messageTop] is the message's top in this layout's own space. A
/// message too tall for the room left between the reactions and the
/// actions gets only that room, and scrolls inside it.
class ChatHoldLayout extends MultiChildLayoutDelegate {
  ChatHoldLayout({
    required this.messageTop,
    required this.gap,
    required this.end,
  });

  final double messageTop;
  final double gap;

  /// Whether the pieces sit at the end side, as your own messages do.
  final bool end;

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
    final room = math.max(0.0, open - actions.height);
    final message = layoutChild(
      ChatHoldPiece.message,
      BoxConstraints(maxWidth: size.width, maxHeight: room),
    );
    final highest = reactions.height + gap;
    final lowest = size.height - actions.height - gap - message.height;
    final top = math.max(highest, math.min(messageTop, lowest));
    double x(Size piece) => end ? size.width - piece.width : 0;
    positionChild(
      ChatHoldPiece.reactions,
      Offset(x(reactions), top - gap - reactions.height),
    );
    positionChild(ChatHoldPiece.message, Offset(x(message), top));
    positionChild(
      ChatHoldPiece.actions,
      Offset(x(actions), top + message.height + gap),
    );
  }

  @override
  bool shouldRelayout(ChatHoldLayout oldDelegate) =>
      oldDelegate.messageTop != messageTop ||
      oldDelegate.gap != gap ||
      oldDelegate.end != end;
}
