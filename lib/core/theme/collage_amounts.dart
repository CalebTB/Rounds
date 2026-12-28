import 'generated/app_spacing.dart';

/// The amounts a collage and the screens that make one are drawn with,
/// where no token names them (the "Rounds · Photos" canvas, photos-2
/// Part B). Each is named once here with its board.
///
/// The collage is one picture drawn at [width] by [height] and scaled
/// whole, words and all, to the room a phone has and to the size it is
/// shared at. So every length inside it is a share of the picture, not of
/// the screen.
abstract final class CollageAmounts {
  /// The most photos in one collage (photos-2, Builds 3; V2CollagePick,
  /// "4 of 6 picked").
  static const int most = 6;

  /// The collage as V2CollageGrid draws it.
  static const double width = 352;
  static const double height = 440;

  /// Round the photos, and either side of the line under them.
  static const double margin = AppSpacing.space3;

  /// Between two photos (V2CollageGrid, V2CollageBig).
  static const double gap = AppSpacing.space1;

  /// The line under the photos: the event's name, its date and the mark.
  static const double foot = 52;

  /// The white edge of a print (V2CollagePrints, `border: 6px`).
  static const double printEdge = 6;

  /// How wide the shared picture is, in pixels. 4 by 5, tall enough to
  /// fill a phone, from photos kept at 2,048 pixels.
  static const int sharedWidth = 1440;
  static const int sharedHeight = 1800;

  /// The most of the room under the top bar the collage takes, so the
  /// layouts and Share still show under it on a small phone. No board
  /// draws one (photos-2 Part B, Decided).
  static const double shareOfRoom = 0.6;

  /// How much of the ground covers a photo that can't be picked while six
  /// are (V2CollagePickFull, `opacity: 0.6`).
  static const double waitingVeil = 0.6;

  /// The number pops on a picked photo from this scale (Motion 58,
  /// `scale(.6)`).
  static const double popFrom = 0.6;

  /// The little picture of a layout (V2CollageGrid, `width="32"
  /// height="38"`): the room round it, the gap between two of its photos,
  /// their corners, and how much more its prints lean than the real ones,
  /// so the lean shows at this size.
  static const double markWidth = 32;
  static const double markHeight = 38;
  static const double markMargin = 2;
  static const double markGap = 1.6;
  static const double markCorner = 2;
  static const double markLean = 3;
}
