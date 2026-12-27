import 'generated/app_spacing.dart';

/// The menu list's sizes, where no token names them (Menus piece 1).
///
/// Hand-written, each named once with the board it comes from.
abstract final class MenuAmounts {
  /// A row's plain icon, in points (V2LookMenu, `width="22"`), centred in
  /// a box as wide as `icon-md`. The icon tokens go from `icon-sm`, 18, to
  /// `icon-md`, 24.
  static const double icon = 22;

  /// The icon of a button at a row's end, such as the × that takes a
  /// recent place off its list, in points (V2Where, `width="16"`). The
  /// icon tokens start at `icon-sm`, 18.
  static const double endButtonIcon = 16;

  /// A button at a row's end reaches this far into the row's `space-4` end
  /// padding, so its `tap-min` box ends `space-1` from the group's edge and
  /// its icon sits near where a tick would (V2Where, `margin-right:
  /// calc(var(--space-3) * -1)`).
  static const double endButtonReach = AppSpacing.space3;
}
