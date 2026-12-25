// Themes piece 1, Part B: "Try a theme", the development-only row under
// Appearance that shows the selected group in the next look. It is how a
// theme is seen until a group can be given one (Part C).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/appearance/group_theme_providers.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/settings/settings_screen.dart';
import 'package:rounds/features/settings/settings_try_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import 'settings_test_kit.dart';

Finder get _row => onSettings(find.widgetWithText(AppListRow, 'Try a theme'));

AppColors _look(WidgetTester tester) => Theme.of(
  tester.element(find.byType(SettingsScreen)),
).extension<AppColors>()!;

Future<void> _open(WidgetTester tester, {required bool offered}) async {
  SharedPreferences.setMockInitialValues({});
  await pumpApp(
    tester,
    auth: FakeAuth.signedInAs(sam),
    overrides: [tryGroupThemeOfferedProvider.overrideWithValue(offered)],
  );
  await openSettings(tester);
}

void main() {
  testWidgets('it is not there unless the build offers it', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
    await openSettings(tester);
    expect(find.byType(SettingsTryTheme), findsOneWidget);
    expect(_row, findsNothing);
    expect(onSettings(find.text('Try a theme')), findsNothing);
  });

  testWidgets('offered, it sits under Appearance and says which look the '
      'group wears', (tester) async {
    await _open(tester, offered: true);
    expect(_row, findsOneWidget);
    expect(
      find.descendant(of: _row, matching: find.text('Original')),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(_row).dy,
      greaterThan(tester.getBottomLeft(onSettings(find.text('Dark'))).dy),
    );
    expect(_look(tester), same(AppColors.light));
  });

  testWidgets('each tap shows the group in the next look, with the '
      'crossfade, and comes back round to the app\'s own', (tester) async {
    await _open(tester, offered: true);
    final looks = [
      ('Ocean', GroupThemeColors.oceanLight),
      ('Forest', GroupThemeColors.forestLight),
      ('Sunset', GroupThemeColors.sunsetLight),
      ('Mono', GroupThemeColors.monoLight),
      ('Original', AppColors.light),
    ];
    var before = AppColors.light;
    for (final (name, colours) in looks) {
      await tester.ensureVisible(_row);
      await tester.pumpAndSettle();
      await tester.tap(_row);
      await tester.pump();
      await tester.pump(AppDurations.durationBase * 0.5);
      expect(
        _look(tester).bg,
        before.lerp(colours, AppEasing.easeSettle.transform(0.5)).bg,
        reason: 'half-way to $name',
      );
      await tester.pumpAndSettle();
      expect(_look(tester), same(colours), reason: name);
      expect(
        find.descendant(of: _row, matching: find.text(name)),
        findsOneWidget,
      );
      before = colours;
    }
  });

  testWidgets('what is tried is for that group only', (tester) async {
    await _open(tester, offered: true);
    await tapAndSettle(tester, _row);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsScreen)),
    );
    expect(container.read(shownGroupThemeProvider), GroupTheme.ocean);
    expect(
      container.read(groupThemeProvider('another-group')),
      GroupTheme.original,
    );
  });
}
