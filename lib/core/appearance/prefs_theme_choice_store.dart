import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme_choice.dart';
import 'theme_choice_store.dart';

/// The Appearance choice kept through `shared_preferences`: iPhone's user
/// defaults, Android's shared preferences.
class PrefsThemeChoiceStore implements ThemeChoiceStore {
  const PrefsThemeChoiceStore();

  /// The one key, under the app's own preferences.
  static const choiceKey = 'theme_choice';

  @override
  Future<ThemeChoice> read() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return ThemeChoice.named(prefs.getString(choiceKey));
    } on Object catch (error) {
      debugPrint('The appearance choice is unknown: $error');
      return ThemeChoice.automatic;
    }
  }

  @override
  Future<void> write(ThemeChoice choice) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(choiceKey, choice.name);
    } on Object catch (error) {
      debugPrint('The appearance choice was not saved: $error');
    }
  }
}
