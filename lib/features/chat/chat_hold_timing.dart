import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';

/// Motion 38's timing, as parts of the hold menu's one opening run: the
/// message lifts, the chat dims and blurs, the menu rises and the reaction
/// row pops, each in `durationFast`, and each spot in the row follows the
/// last by `durationStagger`. Letting go fades it all away in
/// `durationFast`.
///
/// The row has the six, and a seventh spot where the menu opens with one
/// (Motion 74, "The six and the new spot pop in, as today"): [spots] is
/// how many it opened with, so a row of six opens exactly as it always
/// did.
@immutable
class ChatHoldTiming {
  const ChatHoldTiming({required this.spots});

  /// The row of six alone.
  static const six = ChatHoldTiming(spots: _six);

  /// The six and the seventh spot.
  static const seven = ChatHoldTiming(spots: _six + 1);

  static const int _six = 6;

  /// How many spots the row had when the menu opened.
  final int spots;

  /// The whole opening: until the last spot has popped.
  Duration get opening =>
      AppDurations.durationFast + AppDurations.durationStagger * (spots - 1);

  /// The closing: everything fades.
  static const Duration closing = AppDurations.durationFast;

  /// The closing after an emoji was picked: the blur clears as the emoji
  /// flies to its place (Motion 74, `durationBase`).
  static const Duration landing = AppDurations.durationBase;

  /// The lift, the dim and blur, the menu rising and the row popping: the
  /// first `durationFast`.
  Interval get row => _at(Duration.zero);

  /// The spot at [index] in the row: `durationStagger` after the one
  /// before it. A spot that came after the menu opened, as when Rounds+
  /// starts while it shows, pops with the last.
  Interval reaction(int index) =>
      _at(AppDurations.durationStagger * math.min(index, spots - 1));

  Interval _at(Duration start) {
    final total = opening.inMicroseconds;
    return Interval(
      start.inMicroseconds / total,
      (start + AppDurations.durationFast).inMicroseconds / total,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ChatHoldTiming && other.spots == spots;

  @override
  int get hashCode => spots.hashCode;
}
