import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/appearance/prefs_theme_choice_store.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import 'settings_test_kit.dart';

/// Settings' Appearance (Caleb, Dec 5; no board): Automatic, Light or
/// Dark. A pick changes the whole app at once and is kept on the phone.
void main() {
  Color ground(WidgetTester tester) => Theme.of(
    tester.element(onSettings(find.text('Dark'))),
  ).extension<AppColors>()!.bg;

  Future<void> open(WidgetTester tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    SharedPreferences.setMockInitialValues({});
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
    await openSettings(tester);
    // Mid-screen, clear of the top bar, however long Settings grows.
    await Scrollable.ensureVisible(
      tester.element(onSettings(find.text('Dark'))),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('offers Automatic, Light and Dark, with Automatic picked', (
    tester,
  ) async {
    await open(tester);
    for (final label in [
      'APPEARANCE',
      'Automatic',
      'Light',
      'Dark',
      'Automatic matches your phone.',
    ]) {
      expect(onSettings(find.text(label)), findsOneWidget);
    }
    expect(ground(tester), AppColors.light.bg);
  });

  testWidgets('Dark turns the app dark at once and is kept on the phone', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(onSettings(find.text('Dark')));
    await tester.pump();
    expect(ground(tester), AppColors.dark.bg);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(PrefsThemeChoiceStore.choiceKey), 'dark');
  });

  testWidgets('Light holds with the phone in dark; Automatic follows it', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(onSettings(find.text('Light')));
    await tester.pumpAndSettle();
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pump();
    expect(ground(tester), AppColors.light.bg);
    await tester.tap(onSettings(find.text('Automatic')));
    await tester.pump();
    expect(ground(tester), AppColors.dark.bg);
  });
}
