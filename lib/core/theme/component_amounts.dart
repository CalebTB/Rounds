/// The proportions and counts the component boards draw with, where no
/// token names them.
///
/// Hand-written, each named once with the board it comes from.
abstract final class ComponentAmounts {
  /// The switch knob sits this far inside its track on every side (Switch
  /// README, "an on-plum circle 4px smaller than the track"). This is the
  /// knob's shape, not a stroke.
  static const double switchKnobInset = 2;

  /// A disabled switch shows at this opacity (Switch README, "Disabled:
  /// half opacity").
  static const double switchDisabledOpacity = 0.5;

  /// A sheet is as tall as its content, up to this share of the screen
  /// (Sheet README, "up to nine tenths of the screen").
  static const double sheetMaxShare = 0.9;

  /// The empty and error states' message line is at most this many
  /// characters wide (EmptyState README, "at most about 30 characters
  /// wide"; EmptyState and ErrorState previews, `max-width: 30ch`).
  static const int messageMaxCharacters = 30;

  /// The skeleton's title blocks, as shares of the text column, row by row
  /// (Loading preview, `.r-sk.a` 58% and `.r-sk.d` 44%)…
  static const List<double> skeletonTitleWidths = [0.58, 0.44];

  /// …and its second-line blocks (`.r-sk.b` 36% and `.r-sk.e` 52%).
  static const List<double> skeletonDetailWidths = [0.36, 0.52];
}
