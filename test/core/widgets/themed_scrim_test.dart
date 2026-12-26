import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/l10n/app_locale.dart';

/// Sprint 14: switching the phone between light and dark under an open
/// sheet changes the dimmed screen with everything else (`ThemedScrim`).
void main() {
  Widget app() => MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeAnimationDuration: Duration.zero,
    localizationsDelegates: appLocalizationsDelegates,
    home: Scaffold(
      body: Builder(
        builder: (context) => AppButton(
          label: 'More',
          onPressed: () => showAppSheet<void>(
            context: context,
            title: 'Friendsgiving',
            builder: (_) => const SizedBox.shrink(),
          ),
        ),
      ),
    ),
  );

  /// The same button under a screen that keeps the dark theme whatever
  /// the phone has, as the open photo does.
  Widget appWithDarkScreen() => MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeAnimationDuration: Duration.zero,
    localizationsDelegates: appLocalizationsDelegates,
    home: Scaffold(
      body: Theme(
        data: AppTheme.dark,
        child: Builder(
          builder: (context) => AppButton(
            label: 'More',
            onPressed: () => showAppSheet<void>(
              context: context,
              title: 'Sam’s photo',
              builder: (_) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    ),
  );

  Color? scrim(WidgetTester tester) =>
      tester.widget<ModalBarrier>(find.byType(ModalBarrier).last).color;

  testWidgets('an open sheet\'s scrim follows a switch to dark and back', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpWidget(app());
    await tester.tap(find.byType(AppButton));
    await tester.pumpAndSettle();
    expect(scrim(tester), AppColors.light.scrim);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pump();
    await tester.pump();
    expect(scrim(tester), AppColors.dark.scrim);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pump();
    await tester.pump();
    expect(scrim(tester), AppColors.light.scrim);
  });

  testWidgets('a sheet over a screen that keeps dark dims with the dark '
      'scrim, on a light phone too', (tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpWidget(appWithDarkScreen());
    await tester.tap(find.byType(AppButton));
    await tester.pumpAndSettle();
    expect(scrim(tester), AppColors.dark.scrim);
    await tester.pump();
    await tester.pump();
    expect(scrim(tester), AppColors.dark.scrim);
  });
}
