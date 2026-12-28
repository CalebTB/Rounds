import 'photo_amounts.dart';

/// The amounts the event chat's photo cards are drawn with, where no token
/// names them (the "Rounds · Photos" canvas; photos-2, Part A).
/// Hand-written, each named once with its board.
abstract final class PhotoAskAmounts {
  /// How many photos the card shows, the newest: one row
  /// (V2ChatPhotoCount).
  static const int photosShown = PhotoAmounts.chatCardColumns;

  /// A photo pops into its spot from this scale (Motion 57, `mPop` from
  /// `scale(.6)`).
  static const double popFrom = 0.6;
}
