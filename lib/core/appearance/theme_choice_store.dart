import 'theme_choice.dart';

/// Where this phone keeps its Appearance choice. Kept on the phone, not in
/// the account (Caleb, Dec 5): each phone has its own, it applies signed
/// out too, and a reinstall goes back to Automatic.
abstract interface class ThemeChoiceStore {
  /// The saved choice, or Automatic when none is saved or the phone can't
  /// say. Read once, before the first frame, so the app opens in it.
  Future<ThemeChoice> read();

  /// Saves [choice]. A save that fails leaves the choice showing until the
  /// app closes.
  Future<void> write(ThemeChoice choice);
}
