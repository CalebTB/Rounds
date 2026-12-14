import 'generated/app_spacing.dart';

/// The amounts Chat piece 2's cards and the chat's Add menu work with,
/// where no token names them (V2ChatAddMenu, V2HeadcountCard,
/// V2HeadcountDone, Motion 42), and Part E's poll card and New poll
/// (V2PollCard, V2PollAsk).
///
/// Hand-written, each named once with the board it comes from.
abstract final class ChatCardAmounts {
  /// The + and its X beside the message box, in points (V2ChatAddMenu,
  /// `<svg width="20">` in a `tap-min` circle).
  static const double addIcon = 20;

  /// The Add menu is at least this wide (V2ChatAddMenu,
  /// `width: calc(var(--space-8) * 8)`), and grows with large text.
  static const double addMenuMinWidth = AppSpacing.space8 * 8;

  /// An Add menu item's icon on its `avatar-sm` tile (V2ChatAddMenu,
  /// `<svg width="18">`).
  static const double addMenuIcon = 18;

  /// The raised hand on the headcount's `avatar-sm` sunny tile
  /// (V2HeadcountCard, `<svg width="16">`).
  static const double cardIcon = 16;

  /// The tick before your answer's word (V2HeadcountCard, `<svg
  /// width="16">`).
  static const double answerTick = 16;

  /// A row's bar shows its share at this opacity, `lavender` on `fill`, or
  /// `on-plum-muted` on your plum row (V2HeadcountCard, `opacity: 0.35`).
  static const double barOpacity = 0.35;

  /// Each face in a row sits this far over the one before it
  /// (V2HeadcountCard, `margin-left: calc(var(--space-2) * -1)`).
  static const double faceOverlap = AppSpacing.space2;

  /// The most faces a row shows; its count says the rest.
  static const int facesShown = 4;

  /// A row's count is at least this wide, so the faces don't move as it
  /// grows (V2HeadcountCard, `min-width: var(--space-4)`).
  static const double countMinWidth = AppSpacing.space4;

  /// A closed headcount shows at this opacity (V2HeadcountDone, Closed
  /// without one, `opacity: 0.7`).
  static const double closedOpacity = 0.7;

  /// The X that removes a choice on New poll (V2PollAsk, `<svg
  /// width="16">` in a `tap-min` button).
  static const double pollRemoveIcon = 16;

  /// The + before "Add a choice" on New poll (V2PollAsk, `<svg
  /// width="18">`).
  static const double pollAddIcon = 18;

  /// A face drops into its row from this scale (Motion 42, "A face pops
  /// into its row": `mPop` from `scale(0)`).
  static const double facePopFrom = 0;
}
