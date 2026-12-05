import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'prefs_theme_choice_store.dart';
import 'theme_choice.dart';
import 'theme_choice_store.dart';

/// Where the choice is kept. Tests put a fake in its place.
final themeChoiceStoreProvider = Provider<ThemeChoiceStore>(
  (ref) => const PrefsThemeChoiceStore(),
);

/// The choice read in `main()` before the first frame, so the app opens in
/// it with no flash of the other theme.
final themeChoiceAtStartProvider = Provider<ThemeChoice>(
  (ref) => ThemeChoice.automatic,
);

/// The Appearance choice the app shows now.
final themeChoiceProvider =
    NotifierProvider<ThemeChoiceController, ThemeChoice>(
      ThemeChoiceController.new,
    );

/// Holds the Appearance choice: shown at once when picked, then saved.
class ThemeChoiceController extends Notifier<ThemeChoice> {
  @override
  ThemeChoice build() => ref.read(themeChoiceAtStartProvider);

  void pick(ThemeChoice choice) {
    if (choice == state) return;
    state = choice;
    unawaited(ref.read(themeChoiceStoreProvider).write(choice));
  }
}
