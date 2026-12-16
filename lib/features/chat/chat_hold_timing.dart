import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import 'chat_reaction.dart';

/// Motion 38's timing, as parts of the hold menu's one opening run: the
/// message lifts, the chat dims and blurs, the menu rises and the reaction
/// row pops, each in `durationFast`, and each reaction follows the last by
/// `durationStagger`. Letting go fades it all away in `durationFast`.
abstract final class ChatHoldTiming {
  /// The whole opening: until the sixth reaction has popped.
  static final Duration opening =
      AppDurations.durationFast +
      AppDurations.durationStagger * (ChatReaction.values.length - 1);

  /// The closing: everything fades.
  static const Duration closing = AppDurations.durationFast;

  /// The lift, the dim and blur, the menu rising and the row popping: the
  /// first `durationFast`.
  static Interval get row => _at(Duration.zero);

  /// The reaction at [index] in the row: `durationStagger` after the one
  /// before it.
  static Interval reaction(int index) =>
      _at(AppDurations.durationStagger * index);

  static Interval _at(Duration start) {
    final total = opening.inMicroseconds;
    return Interval(
      start.inMicroseconds / total,
      (start + AppDurations.durationFast).inMicroseconds / total,
    );
  }
}
