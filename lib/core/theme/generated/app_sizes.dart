// GENERATED from design/tokens.json by tool/generate_theme.dart.
// Do not edit. Change the token, then run: dart run tool/generate_theme.dart

/// The sizes. Every height is a minimum: rows, buttons and fields grow with the
/// text size instead of clipping.
abstract final class AppSizes {
  /// Smallest tap target on either side. A smaller visual gets invisible
  /// padding up to this.
  static const double tapMin = 44;

  /// Minimum height of the main button at the bottom of a screen.
  static const double buttonLg = 54;

  /// Minimum height of a button inside content.
  static const double buttonMd = 44;

  /// Minimum height of a button inside a row (Pay, Nudge). Its tap target is
  /// still tap-min.
  static const double buttonSm = 32;

  /// Diameter of the round icon button in the top bar.
  static const double iconButton = 36;

  /// Minimum height of a list row. Rows grow with text size; they never clip.
  static const double rowMin = 56;

  /// Height of the top bar, below the status bar inset.
  static const double topBar = 44;

  /// Height of the tab bar, above the home indicator inset.
  static const double tabBar = 49;

  /// Default icon box: tab bar, row icons.
  static const double iconMd = 24;

  /// Icon inside an icon button, chip or banner.
  static const double iconSm = 18;

  /// Avatar inside a dense line: who claimed a bring-list item.
  static const double avatarXs = 24;

  /// Avatar in a list row and in a stack.
  static const double avatarSm = 32;

  /// Avatar in a member row and a chat message.
  static const double avatarMd = 40;

  /// Avatar at the top of a profile.
  static const double avatarLg = 64;

  /// Minimum height of a text field with its floating label.
  static const double fieldMin = 58;

  /// Minimum height of a toast.
  static const double toastMin = 48;

  /// Height of a status chip.
  static const double chipMd = 28;

  /// Height of a compact chip or tag.
  static const double chipSm = 24;

  /// Width of the standard date tile; its height is 4px more.
  static const double dateTile = 48;

  /// Width of the large date tile in the Up next card; its height is 4px more.
  static const double dateTileLg = 56;

  /// Width of the switch track.
  static const double switchWidth = 51;

  /// Height of the switch track; the knob is 4px smaller.
  static const double switchHeight = 31;

  /// On tablets and wide windows the content column stops growing here and
  /// centres.
  static const double contentMax = 560;
}
