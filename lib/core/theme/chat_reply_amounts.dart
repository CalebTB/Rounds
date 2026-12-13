import 'generated/app_spacing.dart';

/// The amounts chat piece 1's replies, quotes and jumps work with, where no
/// token names them (V2ChatReply, Motion 40 · Swipe to reply, Motion 41 ·
/// Jump to the original).
///
/// Hand-written, each named once with the board it comes from.
abstract final class ChatReplyAmounts {
  /// The message box, with the reply bar or the @ list over it, takes at
  /// most this share of the chat's height, so the thread keeps some at the
  /// largest text on a small phone. The box alone takes at most
  /// `ComponentAmounts.chatBoxMaxShare`.
  static const double composerMaxShare = 1 / 2;

  /// A swiped message follows the finger this far and no further, in
  /// points (Motion 40, "The message follows your finger, up to 64 px").
  static const double swipeMost = AppSpacing.space8 * 2;

  /// Past this far, in points, the reply arrow pops in and letting go
  /// starts a reply; before it nothing happens (Motion 40, "past the
  /// line"). The board draws no number: three quarters of the way.
  static const double swipeLine = AppSpacing.space6 * 2;

  /// The lavender glow round a jumped-to message at its brightest, in
  /// points (Motion 41's `mGlow`, `box-shadow: 0 0 0 6px var(--lavender)`).
  static const double glowSpread = 6;

  /// The glow is at its brightest this far through its run (Motion 41's
  /// `mGlow`, `25%`).
  static const double glowPeakAt = 0.25;

  /// While a jump looks for its original, the thread lays out this many
  /// screens of rows either side of what shows, so the original has a
  /// place to glide to.
  static const double jumpReachScreens = 200;

  /// A jump reads at most this many older pages to find its original. The
  /// chat keeps 7 days, which a few pages hold.
  static const int jumpMostPages = 20;
}
