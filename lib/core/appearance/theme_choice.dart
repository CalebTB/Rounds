import 'package:material_ui/material_ui.dart';

/// Which theme Rounds shows, picked in Settings' Appearance (Caleb, Dec 5):
/// the phone's own setting, or always light, or always dark. Automatic is
/// the default.
///
/// The launch cover, Welcome and the QR tile stay light whichever is
/// picked (`KeepLight`).
enum ThemeChoice {
  automatic(ThemeMode.system),
  light(ThemeMode.light),
  dark(ThemeMode.dark);

  const ThemeChoice(this.mode);

  /// What the app root passes to `MaterialApp.themeMode`.
  final ThemeMode mode;

  /// The choice saved as [name], or [automatic] for anything else.
  static ThemeChoice named(String? name) => values.firstWhere(
    (choice) => choice.name == name,
    orElse: () => automatic,
  );
}
