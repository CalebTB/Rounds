import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../theme/theme.dart';

/// One tip on show: the control it points at and what it says (Tip
/// README).
@immutable
class TipStep {
  const TipStep({
    required this.control,
    required this.corner,
    required this.title,
    required this.line,
    required this.index,
    required this.count,
    required this.label,
  }) : assert(index >= 0 && index < count);

  /// The control, in the screen's coordinates.
  final Rect control;

  /// The control's own corner radius: `AppRadii.radiusPill` for a round or
  /// pill-shaped one. The clear spot's corners follow it.
  final double corner;

  /// The app's own name for the thing.
  final String title;

  /// One line of what you can do there.
  final String line;

  /// Which tip this is, from 0, of [count].
  final int index;
  final int count;

  /// What a screen reader hears first: "Tip 2 of 9".
  final String label;

  /// The last tip has Done and no Skip.
  bool get last => index == count - 1;

  /// The clear spot: the control with `space-1` of room round it, its
  /// corners the control's plus that room, never more than half its
  /// shorter side (so a round control gets a circle).
  RRect get spot {
    final rect = control.inflate(TourAmounts.spotRoom);
    final radius = math.min(
      corner + TourAmounts.spotRoom,
      rect.shortestSide / 2,
    );
    return RRect.fromRectAndRadius(rect, Radius.circular(radius));
  }
}
