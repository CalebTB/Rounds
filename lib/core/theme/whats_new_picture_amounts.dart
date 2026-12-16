import 'chat_suggest_amounts.dart';
import 'crew_chat_amounts.dart';
import 'generated/app_sizes.dart';
import 'generated/app_spacing.dart';
import 'whats_new_amounts.dart';

/// The amounts the 1.6 What's new card pictures are drawn with, where no
/// token names them (the pictures on V2WhatsNew, V2WhatsNewCard and
/// V2WhatsNewAlso; whats-new-1, Part C).
///
/// Hand-written, each named once with the board it comes from, as
/// `WhatsNewAmounts` is. Release prep removes these with the 1.6 pictures
/// when the next release's cards replace them (Decided 16).
abstract final class WhatsNewPictureAmounts {
  /// A picture is drawn at least this wide, its width on the boards' phone:
  /// the window, 390 less `space-8` + `space-2` each side, less its
  /// `space-4` padding each side. A narrower window shrinks the whole
  /// picture to fit, as an image, rather than squeeze its drawing (Builds 8:
  /// "the picture keeps its drawn size").
  static const double drawnWidth =
      _boardPhone - 2 * WhatsNewAmounts.sideInset - 2 * AppSpacing.space4;

  /// The boards' artboard width, which [drawnWidth] is measured on.
  static const double _boardPhone = 390;

  /// A reaction in React and reply's drawn reaction row
  /// (`<svg width="22">` in a `button-sm` cell).
  static const double reactionArt = 22;

  /// The gap between the drawn row's reactions (`gap: 2px`), as the chat's
  /// own suggestion row spaces its chips.
  static const double reactionGap = ChatSuggestAmounts.rowGap;

  /// A reaction on React and reply's drawn badges (`<svg width="14">`).
  static const double badgeArt = 14;

  /// The speech bubble in Crew chat's drawn plum tile (`<svg width="22">`),
  /// as the Crew tab's own card draws it.
  static const double tileIcon = CrewChatAmounts.cardIcon;

  /// The icon on a drawn pill button: Add to bring list's plus and Nudge
  /// all's bell (`<svg width="16">`), as the chat's suggestion chips draw
  /// theirs.
  static const double actionIcon = ChatSuggestAmounts.chipIcon;

  /// How far the drawn reaction row and badges sit in from the picture's
  /// edge, past the sender's face (`margin-left: calc(var(--avatar-xs) +
  /// var(--space-2))`), so they line up with the bubble.
  static const double besideFace = AppSizes.avatarXs + AppSpacing.space2;
}
