// GENERATED from design/tokens.json by tool/generate_theme.dart.
// Do not edit. Change the token, then run: dart run tool/generate_theme.dart

import 'package:material_ui/material_ui.dart';

/// The shadow tokens. Read them with `context.shadows`.
@immutable
class AppShadows extends ThemeExtension<AppShadows> {
  const AppShadows({required this.shadowControl, required this.shadowFloat});

  /// Segmented thumb and switch knob.
  final List<BoxShadow> shadowControl;

  /// Toasts, menus and sheets that float over content. Cards never cast a
  /// shadow. In dark, lift comes mostly from the lighter surface; the shadow is
  /// deeper to compensate.
  final List<BoxShadow> shadowFloat;

  /// The light theme.
  static const light = AppShadows(
    shadowControl: [
      BoxShadow(color: Color(0x262A1745), offset: Offset(0, 1), blurRadius: 3),
    ],
    shadowFloat: [
      BoxShadow(
        color: Color(0x332A1745),
        offset: Offset(0, 10),
        blurRadius: 30,
      ),
    ],
  );

  /// The dark theme.
  static const dark = AppShadows(
    shadowControl: [
      BoxShadow(color: Color(0x66000000), offset: Offset(0, 1), blurRadius: 3),
    ],
    shadowFloat: [
      BoxShadow(
        color: Color(0x80000000),
        offset: Offset(0, 10),
        blurRadius: 30,
      ),
    ],
  );

  @override
  AppShadows copyWith({
    List<BoxShadow>? shadowControl,
    List<BoxShadow>? shadowFloat,
  }) {
    return AppShadows(
      shadowControl: shadowControl ?? this.shadowControl,
      shadowFloat: shadowFloat ?? this.shadowFloat,
    );
  }

  @override
  AppShadows lerp(AppShadows? other, double t) {
    if (other == null) return this;
    return AppShadows(
      shadowControl: BoxShadow.lerpList(shadowControl, other.shadowControl, t)!,
      shadowFloat: BoxShadow.lerpList(shadowFloat, other.shadowFloat, t)!,
    );
  }
}
