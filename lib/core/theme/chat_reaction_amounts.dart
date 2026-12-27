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

  /// An emoji's picture is this much of its box (V2EmojiReacted,
  /// V2EmojiYours and V2EmojiWho: `font-size: 13.76px` in a 16 box, 25.8
  /// in 30), so it sits in the box as Rounds' own art does.
  static const double emojiGlyphShare = 0.86;

  /// An emoji's line is as tall as its picture (the same boards,
  /// `line-height: 1`).
  static const double emojiLine = 1;

  /// The icon in the hold row's seventh spot, a face with a plus, in
  /// points (V2ReactMore, `width="22"`), between `icon-sm` and `icon-md`.
  static const double moreIcon = 22;

  /// The stroke of that icon in its 24-unit box (V2ReactMore,
  /// `stroke-width="1.9"`).
  static const double moreIconStroke = 1.9;

  /// The caret in the open seventh spot, in points (V2EmojiPick,
  /// `height: 18px`): `icon-sm`.
  static const double slotCaret = AppSizes.iconSm;

  /// The room kept between the lifted message and the emoji keyboard or
  /// picker under it (V2EmojiPick and V2EmojiPickDroid: `bottom: 364px`
  /// over a keyboard of 336).
  static const double pickerGap = AppSpacing.space6 + AppSpacing.space1;

  /// Google's emoji picker on Android is this tall, over the phone's own
  /// bottom inset (V2EmojiPickDroid: `height: 336px` with the artboard's
  /// 34 inset in it).
  static const double pickerHeight = 302;

  /// On a short screen the picker takes at most this much of the height,
  /// so the message and its row still show over it.
  static const double pickerMaxShare = 0.55;

  /// The flying emoji lands at this scale of the hold row's art (Motion
  /// 74, `scale(0.5)`): about a badge's.
  static const double flightEndScale = 0.5;
}
