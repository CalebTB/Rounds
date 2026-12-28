import 'dart:ui' show Size;

/// The theme picker's sizes, where no token names them (themes-1 Part C).
///
/// Hand-written, each named once with the board it comes from
/// (V2ThemePick, and Motion 72 for the pop).
abstract final class GroupThemeAmounts {
  /// A theme's preview on its row, in points (`width: 88px; height: 56px`).
  static const Size preview = Size(88, 56);

  /// The event tile in a preview (`20px` square, `border-radius: 6px`), and
  /// the gap to the lines beside it (`gap: 6px`).
  static const Size previewTile = Size.square(20);
  static const double previewTileRadius = 6;
  static const double previewTileGap = 6;

  /// The two lines of text beside the tile (`42px` and `28px` by `5px` and
  /// `4px`).
  static const Size previewTitle = Size(42, 5);
  static const Size previewLine = Size(28, 4);

  /// The buttons under them (`34px` and `20px` by `12px`), and the dot
  /// (`10px`).
  static const Size previewButton = Size(34, 12);
  static const Size previewQuiet = Size(20, 12);
  static const Size previewDot = Size.square(10);

  /// The check inside the plum circle of the theme on now, in points
  /// (`width="14"`).
  static const double checkIcon = 14;

  /// The check's size as its pop begins (Motion 72, `scale(.6)`).
  static const double popFrom = 0.6;
}
