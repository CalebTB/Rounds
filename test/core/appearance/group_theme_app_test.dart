// Themes piece 1, Part B (Done when 5), in the whole app on fakes: a
// group's theme shows on its screens, switching to a group with another
// theme changes the look with the crossfade, a group with no theme wears
// the app's own look, and nothing outside a group is themed.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_shell.dart';
import 'package:rounds/core/navigation/group_landing.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/group_theme/group_theme_providers.dart';
import 'package:rounds/features/group_theme/worn_group_themes.dart';
import 'package:rounds/features/settings/settings_screen.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/settings/settings_test_kit.dart'
    show onSettings, openSettings;
import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../navigation/group_switch_test.dart'
    show TwoGroups, containerOf, jordan, sam;

/// The Usuals in Ocean, Climbers in Forest, and a third group with no
/// theme, as a free group has none.
class _Themed {
  _Themed() {
    plain = world.crew.addGroup(
      name: 'Book club',
      members: [sam.id, jordan.id],
    );
  }

  final world = TwoGroups();
  late final String plain;

  Future<void> pump(WidgetTester tester) => pumpApp(
    tester,
    auth: world.auth,
    crew: world.crew,
    events: world.events,
    lastGroup: world.lastGroup,
    overrides: [
      wornGroupThemesProvider.overrideWithValue(
        WornGroupThemes({
          world.usuals: GroupTheme.ocean,
          world.climbers: GroupTheme.forest,
        }, settled: false),
      ),
    ],
  );
}

AppColors _on(WidgetTester tester, Finder finder) =>
    Theme.of(tester.element(finder)).extension<AppColors>()!;

AppColors _tabs(WidgetTester tester) => _on(tester, find.byType(AppShell));

void _reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('a group\'s screens open in its theme, tab bar and all', (
    tester,
  ) async {
    final themed = _Themed();
    await themed.pump(tester);
    expect(_tabs(tester), same(GroupThemeColors.oceanLight));
    expect(
      _on(tester, find.byType(AppTabBar)),
      same(GroupThemeColors.oceanLight),
    );
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('switching to a group with another theme crossfades to it, '
      'and back', (tester) async {
    final themed = _Themed();
    await themed.pump(tester);
    final container = containerOf(tester);

    selectGroup(container.read, themed.world.climbers);
    await tester.pump();
    expect(_tabs(tester).bg, GroupThemeColors.oceanLight.bg);
    await tester.pump(AppDurations.durationBase * 0.5);
    final half = GroupThemeColors.oceanLight.lerp(
      GroupThemeColors.forestLight,
      AppEasing.easeSettle.transform(0.5),
    );
    expect(_tabs(tester).bg, half.bg);
    expect(_tabs(tester).plum, half.plum);
    await tester.pumpAndSettle();
    expect(_tabs(tester), same(GroupThemeColors.forestLight));

    selectGroup(container.read, themed.world.usuals);
    await tester.pumpAndSettle();
    expect(_tabs(tester), same(GroupThemeColors.oceanLight));
  });

  testWidgets('a group with no theme wears the app\'s own look, faded to '
      'from the last group\'s', (tester) async {
    final themed = _Themed();
    await themed.pump(tester);
    final container = containerOf(tester);

    selectGroup(container.read, themed.plain);
    await tester.pump();
    await tester.pump(AppDurations.durationBase * 0.5);
    expect(
      _tabs(tester).bg,
      GroupThemeColors.oceanLight
          .lerp(AppColors.light, AppEasing.easeSettle.transform(0.5))
          .bg,
    );
    await tester.pumpAndSettle();
    expect(_tabs(tester), same(AppColors.light));
  });

  testWidgets('under Reduce Motion a switch is a plain cut', (tester) async {
    _reduceMotion(tester);
    final themed = _Themed();
    await themed.pump(tester);
    final container = containerOf(tester);

    selectGroup(container.read, themed.world.climbers);
    await tester.pump();
    expect(_tabs(tester), same(GroupThemeColors.forestLight));
    await tester.pumpAndSettle();
    expect(_tabs(tester), same(GroupThemeColors.forestLight));
  });

  testWidgets('Settings opened inside a group wears its theme, and Dark '
      'turns it to the theme\'s dark side at once', (tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    final themed = _Themed();
    await themed.pump(tester);
    await openSettings(tester);
    expect(
      _on(tester, find.byType(SettingsScreen)),
      same(GroupThemeColors.oceanLight),
    );

    await Scrollable.ensureVisible(
      tester.element(onSettings(find.text('Dark'))),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(onSettings(find.text('Dark')));
    await tester.pump();
    expect(
      _on(tester, find.byType(SettingsScreen)),
      same(GroupThemeColors.oceanDark),
    );
  });

  testWidgets('signed out, Welcome keeps the app\'s own look whatever a '
      'group wears', (tester) async {
    await pumpApp(
      tester,
      auth: FakeAuth.signedOut(),
      overrides: [
        wornGroupThemesProvider.overrideWithValue(
          const _Everywhere(GroupTheme.mono),
        ),
      ],
    );
    expect(_on(tester, find.byType(WelcomeScreen)), same(AppColors.light));
  });

  testWidgets('with no theme picked for any group, the app looks as it did', (
    tester,
  ) async {
    final world = TwoGroups();
    await world.pump(tester);
    expect(_tabs(tester), same(AppColors.light));
    selectGroup(containerOf(tester).read, world.climbers);
    await tester.pump();
    expect(_tabs(tester), same(AppColors.light));
    await tester.pumpAndSettle();
    expect(_tabs(tester), same(AppColors.light));
  });
}

/// Every group in one theme.
class _Everywhere extends WornGroupThemes {
  const _Everywhere(this.theme) : super(const {}, settled: false);

  final GroupTheme theme;

  @override
  GroupTheme themeOf(String groupId) => theme;
}
