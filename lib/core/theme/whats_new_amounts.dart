import 'generated/app_sizes.dart';
import 'generated/app_spacing.dart';

/// The amounts What's new is drawn with, where no token names them
/// (V2WhatsNew, V2WhatsNewCard, V2WhatsNewAlso, V2WhatsNewOne,
/// V2SettingsWhatsNew; the Window component).
///
/// Hand-written, each named once with the board it comes from, as
/// `ChatReactionAmounts.holdBlur` is (whats-new-1 plan, Decided 2).
abstract final class WhatsNewAmounts {
  /// How much the app behind the deck is blurred (`filter: blur(20px)`).
  /// The chat hold menu's is 6 (`ChatReactionAmounts.holdBlur`).
  static const double backdropBlur = 20;

  /// The veil of `bg` over the blur, the same in light and dark
  /// (`background: var(--bg); opacity: 0.7`).
  static const double veilOpacity = 0.7;

  /// A neighbour window peeking in beside the current one is drawn at this
  /// size (V2WhatsNewCard, `scale(.94)`)…
  static const double peekScale = 0.94;

  /// …and this opacity (`opacity: .7`). Motion 46 grows the next window
  /// from [peekScale] to full size as it comes in.
  static const double peekOpacity = 0.7;

  /// A window's inset from each side of the screen, so its neighbours can
  /// peek in (`margin: 0 calc(var(--space-8) + var(--space-2))`). The
  /// heading and the button line up with it.
  static const double sideInset = AppSpacing.space8 + AppSpacing.space2;

  /// A dot under the deck, in points (`width: 6px; height: 6px`)…
  static const double dot = 6;

  /// …the gap between dots (`gap: 6px`)…
  static const double dotGap = 6;

  /// …and the current card's dot, a wide pill (`width: var(--space-6)`).
  static const double dotCurrentWidth = AppSpacing.space6;

  /// The sparkle in the overline over the heading (`<svg width="16">`).
  static const double overlineIcon = 16;

  /// The pin before a card's "where" line (`<svg width="14">`).
  static const double whereIcon = 14;

  /// The icon in each Also new line's tile (`<svg width="18">`), in a
  /// `button-sm` tile.
  static const double alsoIcon = AppSizes.iconSm;

  /// A card's picture is this wide for its height (`aspect-ratio: 16 / 9`).
  static const double pictureAspect = 16 / 9;

  /// The coral ring around the new thing in a card's picture
  /// (`box-shadow: 0 0 0 2px var(--coral)`)…
  static const double ringWidth = 2;

  /// …and its `coral-tint` halo, measured from the thing's edge
  /// (`0 0 0 6px var(--coral-tint)`).
  static const double ringHalo = 6;
}
