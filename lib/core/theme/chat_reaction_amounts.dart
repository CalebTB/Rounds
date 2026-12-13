import 'generated/app_sizes.dart';
import 'generated/app_spacing.dart';

/// The sizes and amounts chat piece 1's hold menu and reactions draw with,
/// where no token names them (V2ChatHold, V2ChatReactions,
/// V2ReactionPack, Motion 38 and Motion 39).
///
/// Hand-written, each named once with the board it comes from.
abstract final class ChatReactionAmounts {
  /// A reaction in the hold menu's row, in points (V2ChatHold and
  /// V2ReactionPack, `width="30"`: "30 in the hold row"). Between
  /// `icon-md` and `avatar-sm`.
  static const double holdArt = 30;

  /// A reaction in Who reacted's rows (V2ChatWhoReacted and
  /// V2ReactionPack, `width="24"`: "24 in Who reacted"): `icon-md`.
  static const double whoArt = AppSizes.iconMd;

  /// A reaction on a badge under a message, and on Who reacted's filters
  /// (V2ChatReactions and V2ReactionPack, `width="16"`: "16 on the
  /// badges").
  static const double badgeArt = 16;

  /// Round the hold row's reactions and between them (V2ChatHold,
  /// `padding` and `gap: calc(var(--space-1) * 0.5)`).
  static const double rowInset = AppSpacing.space1 / 2;

  /// The icons on the hold menu's Reply, Copy, Report and Delete, in
  /// points (V2ChatHold, `width="20"`), between `icon-sm` and `icon-md`.
  static const double menuIcon = 20;

  /// The hold menu's actions are at least this wide (V2ChatHold,
  /// `width: calc(var(--space-8) * 7)`), and wider when their words are.
  static const double menuMinWidth = AppSpacing.space8 * 7;

  /// The reaction row reads at this opacity offline, and does nothing
  /// (V2ChatHold's Offline state, `opacity: 0.4`).
  static const double offlineRowOpacity = 0.4;

  /// The held message grows to this scale as it lifts (V2ChatHold and
  /// Motion 38, `scale(1.03)`).
  static const double liftScale = 1.03;

  /// The thread behind the hold menu blurs this much, as a standard
  /// deviation in points (V2ChatHold, `backdrop-filter: blur(6px)`).
  static const double holdBlur = 6;

  /// A count above this reads as "9+" on a badge (chat piece 1's plan,
  /// Builds 4: "Past 9 it reads 9+").
  static const int badgeCountMax = 9;

  /// The badges sit this far up into the bubble over them (V2ChatReactions:
  /// `margin-top: calc(var(--space-1) * -1)` under the column's
  /// `calc(var(--space-1) * 0.5)` gap).
  static const double badgeOverlap = AppSpacing.space1 / 2;
}
