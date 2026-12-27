/// The app icon picker's sizes, where no token names them (plus-2 Part B).
///
/// Hand-written, each named once with the board it comes from.
abstract final class AppIconAmounts {
  /// An icon's picture on its row in the picker, in points (V2AppIconPick,
  /// `width="48"`).
  static const double rowArt = 48;

  /// How round a picture's corners are, as a share of its width: the
  /// iPhone's own icon shape (V2AppIconPick, `border-radius: 10.7376px` on
  /// 48; V2SettingsAppIcon, `8.0532px` on 36).
  static const double cornerShare = 0.2237;

  /// The check inside the plum circle of the icon that is on, in points
  /// (V2AppIconPick, `width="14"`).
  static const double checkIcon = 14;

  /// The padlock on an icon a free group can't pick, in points
  /// (V2AppIconLocked, `width="20"`).
  static const double lockIcon = 20;

  /// The check's size as its pop begins (Motion 63, `mPop`: `scale(.6)`).
  static const double popFrom = 0.6;
}
