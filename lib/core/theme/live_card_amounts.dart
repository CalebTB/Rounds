/// Amounts the chat's live cards draw that no token names (Chat piece 5:
/// V2ChatCardRsvp, V2ChatCardPoll, V2ChatCardGone).
abstract final class LiveCardAmounts {
  /// The struck-through calendar on a gone card's `avatar-md` tile
  /// (V2ChatCardGone, `<svg width="20">`).
  static const double goneIcon = 20;

  /// Open's chevron (V2ChatCardRsvp, `<svg width="16">`).
  static const double openChevron = 16;

  /// A date poll's card shows at most this many days, then "and 2 more
  /// days" (chat-5 plan, Decided).
  static const int daysShown = 4;

  /// How wide a card's skeleton bars are, as shares of their row
  /// (MotionChatCardSettles): who made it, its name, its day and place,
  /// and the words at its foot.
  static const double skeletonMaker = 0.45;
  static const double skeletonTitle = 0.6;
  static const double skeletonDetail = 0.75;
  static const double skeletonFooter = 0.5;
}
