import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The parts of a frame laid out to fill.
enum WindowPart { heading, body, footer }

/// Lays a frame out to fill the room (WindowLayout.fills): the heading at
/// the top and the footer at the bottom, each at its own height across the
/// width, and the body between them, [gap] from each.
///
/// It tells [onBodyRoom] how tall the body may be, which can be less than
/// nothing when the heading and the footer alone are taller than the room;
/// the body is then laid out with no height rather than overflowing, and
/// the frame turns to scrolling after the frame.
class WindowFillsLayout extends MultiChildLayoutDelegate {
  WindowFillsLayout({required this.gap, required this.onBodyRoom});

  final double gap;
  final void Function(double bodyRoom, Size room) onBodyRoom;

  @override
  void performLayout(Size size) {
    final across = BoxConstraints.tightFor(width: size.width);
    final heading = layoutChild(WindowPart.heading, across);
    final footer = layoutChild(WindowPart.footer, across);
    final room = size.height - heading.height - footer.height - 2 * gap;
    onBodyRoom(room, size);
    layoutChild(
      WindowPart.body,
      BoxConstraints.tight(Size(size.width, math.max(0, room))),
    );
    positionChild(WindowPart.heading, Offset.zero);
    positionChild(WindowPart.body, Offset(0, heading.height + gap));
    positionChild(
      WindowPart.footer,
      Offset(0, math.max(heading.height + gap, size.height - footer.height)),
    );
  }

  @override
  bool shouldRelayout(WindowFillsLayout oldDelegate) => gap != oldDelegate.gap;
}
