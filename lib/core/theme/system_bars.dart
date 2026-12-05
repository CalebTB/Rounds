import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// How the phone draws its status bar's clock and icons, and the Android
/// navigation bar's buttons, over a ground: dark on a light one, light on
/// a dark one.
///
/// Hand-written: the tokens don't name the system bars. iPhone reads the
/// ground (`statusBarBrightness`), Android the icons
/// (`statusBarIconBrightness`), so each style sets both. The status and
/// navigation bars are see-through, as the boards draw the status bar on
/// iPhone.
///
/// The app root puts its theme's `SystemLook.bars` over every screen; a
/// screen on another ground puts its own over itself while it shows
/// (`AnnotatedRegion`).
abstract final class SystemBars {
  /// Dark icons over a light ground: `bg` in the light theme.
  static const SystemUiOverlayStyle onLight = SystemUiOverlayStyle(
    statusBarColor: _seeThrough,
    statusBarBrightness: Brightness.light,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: _seeThrough,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  /// Light icons over a dark ground: `bg` in the dark theme, and `plum`
  /// in both, as on the launch and Welcome screens.
  static const SystemUiOverlayStyle onDark = SystemUiOverlayStyle(
    statusBarColor: _seeThrough,
    statusBarBrightness: Brightness.dark,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: _seeThrough,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  /// Over `plum`, as on the launch and Welcome screens, in both themes.
  static const SystemUiOverlayStyle onPlum = onDark;

  static const Color _seeThrough = Color(0x00000000);
}

/// Which of Apple's own button styles sits on a theme's ground: its black
/// style on a light one, its white style on a dark one (set 1's build
/// notes). Apple allows only its own colours, so the button reads this
/// instead of a token.
enum AppleButtonTone { black, white }

/// What the phone's own pieces look like over a theme's `bg`, so that no
/// widget has to ask which theme is showing. Read it with
/// `context.systemLook`.
@immutable
class SystemLook extends ThemeExtension<SystemLook> {
  const SystemLook({required this.bars, required this.appleButton});

  /// The status and navigation bar icons over `bg`.
  final SystemUiOverlayStyle bars;

  /// Apple's button over `bg` or `surface`.
  final AppleButtonTone appleButton;

  /// The light theme: dark icons, Apple's black button.
  static const light = SystemLook(
    bars: SystemBars.onLight,
    appleButton: AppleButtonTone.black,
  );

  /// The dark theme: light icons, Apple's white button.
  static const dark = SystemLook(
    bars: SystemBars.onDark,
    appleButton: AppleButtonTone.white,
  );

  @override
  SystemLook copyWith({
    SystemUiOverlayStyle? bars,
    AppleButtonTone? appleButton,
  }) {
    return SystemLook(
      bars: bars ?? this.bars,
      appleButton: appleButton ?? this.appleButton,
    );
  }

  /// The phone's pieces switch at once, never part-way.
  @override
  SystemLook lerp(SystemLook? other, double t) =>
      other == null || t < 0.5 ? this : other;
}
