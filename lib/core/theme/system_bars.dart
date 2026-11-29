import 'package:flutter/services.dart';

/// How the phone draws its status bar's clock and icons over a ground:
/// dark on a light one, light on a dark one.
///
/// Hand-written: the tokens don't name the system bars. iPhone reads the
/// ground (`statusBarBrightness`), Android the icons
/// (`statusBarIconBrightness`), so each style sets both. On Android the
/// status bar is see-through, as the boards draw it on iPhone. The
/// navigation bar is left as the phone has it.
///
/// The app root puts [onBg] over every screen; a screen on another ground
/// puts its own over itself while it shows (`AnnotatedRegion`).
abstract final class SystemBars {
  /// Over `bg`, the ground of every screen in the light theme.
  static const SystemUiOverlayStyle onBg = SystemUiOverlayStyle(
    statusBarColor: _seeThrough,
    statusBarBrightness: Brightness.light,
    statusBarIconBrightness: Brightness.dark,
  );

  /// Over `plum`, as on Welcome.
  static const SystemUiOverlayStyle onPlum = SystemUiOverlayStyle(
    statusBarColor: _seeThrough,
    statusBarBrightness: Brightness.dark,
    statusBarIconBrightness: Brightness.light,
  );

  static const Color _seeThrough = Color(0x00000000);
}
