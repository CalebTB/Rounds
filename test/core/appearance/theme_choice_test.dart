import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/appearance/prefs_theme_choice_store.dart';
import 'package:rounds/core/appearance/theme_choice.dart';
import 'package:rounds/core/appearance/theme_choice_providers.dart';
import 'package:rounds/core/appearance/theme_choice_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Settings' Appearance choice (Caleb, Dec 5): kept on the phone, read
/// before the first frame, shown at once when picked.
class _FakeStore implements ThemeChoiceStore {
  final saved = <ThemeChoice>[];

  @override
  Future<ThemeChoice> read() async => ThemeChoice.automatic;

  @override
  Future<void> write(ThemeChoice choice) async => saved.add(choice);
}

void main() {
  test('each choice maps to the theme mode the app root takes', () {
    expect(ThemeChoice.automatic.mode, ThemeMode.system);
    expect(ThemeChoice.light.mode, ThemeMode.light);
    expect(ThemeChoice.dark.mode, ThemeMode.dark);
  });

  group('kept on the phone', () {
    test('with nothing saved it is Automatic', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await const PrefsThemeChoiceStore().read(), ThemeChoice.automatic);
    });

    test('a saved choice reads back', () async {
      SharedPreferences.setMockInitialValues({});
      const store = PrefsThemeChoiceStore();
      await store.write(ThemeChoice.dark);
      expect(await store.read(), ThemeChoice.dark);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(PrefsThemeChoiceStore.choiceKey), 'dark');
    });

    test('anything it doesn\'t know reads as Automatic', () async {
      SharedPreferences.setMockInitialValues({
        PrefsThemeChoiceStore.choiceKey: 'sepia',
      });
      expect(await const PrefsThemeChoiceStore().read(), ThemeChoice.automatic);
    });
  });

  group('the choice the app shows', () {
    test('starts as read before the first frame', () {
      final container = ProviderContainer(
        overrides: [
          themeChoiceAtStartProvider.overrideWithValue(ThemeChoice.dark),
          themeChoiceStoreProvider.overrideWithValue(_FakeStore()),
        ],
      );
      addTearDown(container.dispose);
      expect(container.read(themeChoiceProvider), ThemeChoice.dark);
    });

    test('a pick shows at once and is saved; the same pick saves nothing', () {
      final store = _FakeStore();
      final container = ProviderContainer(
        overrides: [themeChoiceStoreProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);
      final controller = container.read(themeChoiceProvider.notifier);
      expect(container.read(themeChoiceProvider), ThemeChoice.automatic);
      controller.pick(ThemeChoice.light);
      expect(container.read(themeChoiceProvider), ThemeChoice.light);
      controller.pick(ThemeChoice.light);
      expect(store.saved, [ThemeChoice.light]);
    });
  });
}
