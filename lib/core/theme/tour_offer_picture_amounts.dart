import 'generated/app_spacing.dart';
import 'whats_new_amounts.dart';

/// The amounts the tour's offer draws its small picture of a tip with,
/// where no token names them (V2TourOffer: Home's top bar with New ringed
/// in coral and a tip under it; tour-1, Part C).
///
/// Hand-written, each named once with the board, as
/// `WhatsNewPictureAmounts` is. The picture is a drawing, not the app: it
/// keeps these sizes at every text size and shrinks whole in a narrower
/// window.
abstract final class TourOfferPictureAmounts {
  /// The picture is drawn at least this wide, its width on the boards'
  /// phone: the window, 390 less `space-8` + `space-2` each side, less its
  /// `space-4` padding each side, as What's new's pictures are.
  static const double drawnWidth =
      _boardPhone - 2 * WhatsNewAmounts.sideInset - 2 * AppSpacing.space4;

  /// The boards' artboard width, which [drawnWidth] is measured on.
  static const double _boardPhone = 390;

  /// A drawn control in the top bar, the bell, New and the face, and the
  /// drawn card under the tip (`width: 22px; height: 22px`).
  static const double control = 22;

  /// The icon on a drawn control (`<svg width="12">`).
  static const double controlIcon = 12;

  /// Between the drawn controls, inside the drawn selector, and between
  /// the tip's lines (`gap: 6px`).
  static const double gap = 6;

  /// The drawn selector's room round its tile (`padding: 3px … 3px 3px`)…
  static const double selectorRoom = 3;

  /// …and after its name (`padding-right: 10px`).
  static const double selectorEnd = 10;

  /// The drawn selector's tile (`width: 16px`).
  static const double selectorTile = 16;

  /// A drawn line of words: the selector's name, the tip's title and line
  /// (`height: 6px`)…
  static const double bar = 6;

  /// …the selector's name this long (`width: 44px`)…
  static const double nameBar = 44;

  /// …the tip's title this long (`width: 64px`)…
  static const double titleBar = 64;

  /// …and its line this long (`width: 110px`).
  static const double lineBar = 110;

  /// The coral ring round the drawn New (`0 0 0 2px var(--coral)`)…
  static const double ringWidth = 2;

  /// …and its `coral-tint` halo, measured from New's edge
  /// (`0 0 0 5px var(--coral-tint)`): a point smaller than the real
  /// spot's, as the drawing is smaller.
  static const double ringHalo = 5;

  /// The drawn tip (`width: 150px`)…
  static const double tipWidth = 150;

  /// …in from the picture's end edge (`margin-right: 2px`)…
  static const double tipEnd = 2;

  /// …padded (`padding: 10px`).
  static const double tipPadding = 10;

  /// The tip's pointer, a square turned 45° (`width: 10px`)…
  static const double pointerSize = 10;

  /// …standing this far out over the tip's top edge (`top: -5px`)…
  static const double pointerOut = 5;

  /// …this far in from the tip's end edge (`right: 38px`)…
  static const double pointerEnd = 38;

  /// …with its corners rounded this much (`border-radius: 2px`).
  static const double pointerRadius = 2;

  /// The gap above the tip's dots and button (`margin-top: 2px`).
  static const double footGap = 2;

  /// A drawn dot (`width: 4px; height: 4px`)…
  static const double dot = 4;

  /// …the current one stretched into the pill (`width: 12px`)…
  static const double dotCurrentWidth = 12;

  /// …with this between them (`gap: 3px`).
  static const double dotGap = 3;

  /// The tip's drawn Next button (`width: 34px; height: 14px`).
  static const double buttonWidth = 34;
  static const double buttonHeight = 14;
}
