import 'generated/app_motion.dart';
import 'generated/app_spacing.dart';

/// The amounts Chat piece 2's crew chat works with, where no token names
/// them (V2CrewChatCard, V2CrewChatEmpty, Motion 13 · Little things tile
/// 4).
///
/// Hand-written, each named once with the board it comes from.
abstract final class CrewChatAmounts {
  /// The speech bubble on the crew chat card's plum tile, in points
  /// (V2CrewChatCard, `<svg width="22">` in an `avatar-md` tile).
  static const double cardIcon = 22;

  /// Each face of the empty crew chat's stack sits this far over the one
  /// before it (V2CrewChatEmpty, `margin-left: calc(var(--space-3) * -1)`).
  static const double facesOverlap = AppSpacing.space3;

  /// The most faces the empty crew chat stacks (V2CrewChatEmpty draws
  /// five).
  static const int facesShown = 5;

  /// Each face drifts this far either side of its place, in points
  /// (Motion 13 tile 4, `driftL`/`driftR`: `translateX(-6px)` to `6px`).
  static const double faceDrift = 6;

  /// One drift across, before it drifts back (Motion 13 tile 4, "2.6 s",
  /// `alternate`): three of `duration-loader`'s breaths, the nearest the
  /// tokens come.
  static final Duration driftAcross = AppDurations.durationLoader * 3;
}
