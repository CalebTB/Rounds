// Themes piece 1, Part C, in the whole app on fakes: Group settings' Theme
// row and the picker it opens (V2ThemeSettings, V2ThemePick,
// V2ThemePicked, V2ThemeFailed, V2ThemeMember), a friend's phone following
// the owner's pick (Done when 4), and a free group seeing nothing of it.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/appearance/group_theme_providers.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/group_theme/group_theme_mark.dart';
import 'package:rounds/features/group_theme/group_theme_screen.dart';
import 'package:rounds/features/group_theme/group_theme_view.dart';
import 'package:rounds/features/manage/manage_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/real_font.dart';
import '../manage/manage_test_kit.dart' show manageRowTitles;
import 'group_theme_kit.dart';

void main() {
  setUpAll(loadRoboto);

  group('the Theme row', () {
    testWidgets('the owner\'s sits under Group photo with the theme\'s '
        'name, and opens the picker', (tester) async {
      final world = ThemeWorld();
      await world.pump(tester);
      final titles = manageRowTitles(tester);
      expect(
        titles.indexOf(strings.groupThemeTitle),
        titles.indexOf(strings.manageGroupPhoto) + 1,
      );
      expect(
        find.descendant(of: settingsRow(), matching: find.text('Original')),
        findsOneWidget,
      );
      await openPicker(tester);
      expect(find.byType(GroupThemeScreen), findsOneWidget);
      expect(topBarText(strings.manageTitle), findsOneWidget);
      expect(
        onPicker(find.text('How Rounds looks for everyone in The Usuals.')),
        findsOneWidget,
      );
    });

    testWidgets('a member reads it under Owner, can\'t open it, and the '
        'line under it names the theme', (tester) async {
      final world = ThemeWorld(
        me: jordan,
        picks: (usuals) => {usuals: GroupTheme.ocean},
      );
      await world.pump(tester);
      final titles = manageRowTitles(tester);
      expect(
        titles.indexOf(strings.groupThemeTitle),
        titles.indexOf(strings.manageOwnerHeading) + 1,
      );
      expect(
        find.descendant(of: settingsRow(), matching: find.text('Ocean')),
        findsOneWidget,
      );
      expect(tester.widget<AppListRow>(settingsRow()).onTap, isNull);
      expect(find.text(strings.groupThemeOnlyOwner), findsOneWidget);
      expect(find.text(strings.manageOnlyOwner), findsNothing);
    });

    for (final (name, me) in [('owner', sam), ('member', jordan)]) {
      testWidgets('a free group shows its $name nothing of themes, even '
          'with a pick kept from before', (tester) async {
        final world = ThemeWorld(
          me: me,
          plus: false,
          picks: (usuals) => {usuals: GroupTheme.ocean},
        );
        await world.pump(tester);
        expect(settingsRow(), findsNothing);
        expect(find.text(strings.groupThemeOnlyOwner), findsNothing);
        if (me == jordan) {
          expect(find.text(strings.manageOnlyOwner), findsOneWidget);
        }
        expect(coloursOn(tester, ManageScreen), same(AppColors.light));
      });
    }

    testWidgets('it opens when Rounds+ starts, and goes when it ends, with '
        'the look: a pick from before comes back with it', (tester) async {
      final world = ThemeWorld(
        plus: false,
        picks: (usuals) => {usuals: GroupTheme.forest},
      );
      await world.pump(tester);
      world.limits.change(world.usuals, fakePlusGroupLimits);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: settingsRow(), matching: find.text('Forest')),
        findsOneWidget,
      );
      expect(
        coloursOn(tester, ManageScreen),
        same(GroupThemeColors.forestLight),
      );
      world.limits.change(world.usuals, fakeFreeGroupLimits);
      await tester.pumpAndSettle();
      expect(settingsRow(), findsNothing);
      expect(coloursOn(tester, ManageScreen), same(AppColors.light));
      expect(world.themes.picks, {world.usuals: GroupTheme.forest});
    });
  });

  group('every way into Group settings', () {
    testWidgets('opens the picker over it, and back comes there again', (
      tester,
    ) async {
      final world = ThemeWorld();
      await world.pump(tester);
      final router = GoRouter.of(tester.element(find.byType(AppTabBar)));
      for (final settings in [
        AppRoutes.crewManage,
        AppRoutes.groupSettingsOn(AppRoutes.home),
        AppRoutes.groupSettingsOverSettingsOn(AppRoutes.money),
        AppRoutes.youGroupManageOn(AppRoutes.events, world.usuals),
      ]) {
        router.go(settings);
        await tester.pumpAndSettle();
        await openPicker(tester);
        expect(find.byType(GroupThemeView), findsOneWidget, reason: settings);
        await tester.tap(topBarText(strings.manageTitle));
        await tester.pumpAndSettle();
        expect(find.byType(GroupThemeScreen), findsNothing, reason: settings);
        expect(find.byType(ManageScreen), findsOneWidget, reason: settings);
        // Back to the tab's root: another tab keeps its pages.
        router.go('/${Uri.parse(settings).pathSegments.first}');
        await tester.pumpAndSettle();
      }
    });

    testWidgets('from Your groups it picks for the group it was opened for, '
        'and the app keeps the selected group\'s look', (tester) async {
      final world = ThemeWorld();
      final climbers = world.crew.addGroup(
        name: 'Climbers',
        members: [sam.id, jordan.id],
      );
      world.limits.byGroup[climbers] = fakePlusGroupLimits;
      await world.pump(tester);
      final router = GoRouter.of(tester.element(find.byType(AppTabBar)))
        ..go(AppRoutes.crew);
      await tester.pumpAndSettle();
      router.go(AppRoutes.youGroupManageOn(AppRoutes.home, climbers));
      await tester.pumpAndSettle();
      await openPicker(tester);
      expect(
        onPicker(find.text('How Rounds looks for everyone in Climbers.')),
        findsOneWidget,
      );
      await tester.tap(themeRow(GroupTheme.mono));
      await tester.pumpAndSettle();
      expect(checked(tester), GroupTheme.mono);
      expect(world.themes.picks, {climbers: GroupTheme.mono});
      expect(coloursOn(tester, GroupThemeScreen), same(AppColors.light));
    });
  });

  group('the picker', () {
    testWidgets('a tap changes the look at once, before the save lands: the '
        'check moves and the app crossfades', (tester) async {
      final world = ThemeWorld();
      await world.pump(tester);
      await openPicker(tester);
      expect(checked(tester), GroupTheme.original);
      final save = world.themes.holdSet = Completer<void>();

      await tester.tap(themeRow(GroupTheme.ocean));
      await tester.pump();
      expect(checked(tester), GroupTheme.ocean);
      await tester.pump(AppDurations.durationBase * 0.5);
      expect(
        coloursOn(tester, GroupThemeScreen).bg,
        AppColors.light
            .lerp(
              GroupThemeColors.oceanLight,
              AppEasing.easeSettle.transform(0.5),
            )
            .bg,
      );
      await tester.pumpAndSettle();
      expect(
        coloursOn(tester, GroupThemeScreen),
        same(GroupThemeColors.oceanLight),
      );
      expect(world.themes.picks, isEmpty);

      save.complete();
      await tester.pumpAndSettle();
      expect(world.themes.picks, {world.usuals: GroupTheme.ocean});
      expect(checked(tester), GroupTheme.ocean);
      expect(find.text(strings.groupThemeFailed), findsNothing);

      await tester.tap(topBarText(strings.manageTitle));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: settingsRow(), matching: find.text('Ocean')),
        findsOneWidget,
      );
    });

    testWidgets('a save that fails puts the look back and says so, and '
        'Retry tries the same theme again', (tester) async {
      final world = ThemeWorld(picks: (usuals) => {usuals: GroupTheme.sunset});
      await world.pump(tester);
      await openPicker(tester);
      world.themes.setError = Exception('no connection');
      await tester.tap(themeRow(GroupTheme.mono));
      await tester.pumpAndSettle();
      expect(find.text(strings.groupThemeFailed), findsOneWidget);
      expect(checked(tester), GroupTheme.sunset);
      expect(
        coloursOn(tester, GroupThemeScreen),
        same(GroupThemeColors.sunsetLight),
      );

      world.themes.setError = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(find.text(strings.groupThemeFailed), findsNothing);
      expect(checked(tester), GroupTheme.mono);
      expect(world.themes.picks, {world.usuals: GroupTheme.mono});
    });

    testWidgets('another pick sends the last one\'s toast away, so its '
        'Retry can\'t undo it', (tester) async {
      final world = ThemeWorld(picks: (usuals) => {usuals: GroupTheme.sunset});
      await world.pump(tester);
      await openPicker(tester);
      world.themes.setError = Exception('no connection');
      await tester.tap(themeRow(GroupTheme.mono));
      await tester.pumpAndSettle();
      expect(find.text(strings.groupThemeFailed), findsOneWidget);

      world.themes.setError = null;
      await tester.tap(themeRow(GroupTheme.forest));
      await tester.pumpAndSettle();
      expect(find.text(strings.groupThemeFailed), findsNothing);
      expect(checked(tester), GroupTheme.forest);
      expect(world.themes.picks, {world.usuals: GroupTheme.forest});
    });

    testWidgets('each row wears its own theme, on the side the phone is on', (
      tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      for (final brightness in Brightness.values) {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        await tester.pumpWidget(const SizedBox.shrink());
        await ThemeWorld().pump(tester);
        await openPicker(tester);
        for (final theme in GroupTheme.values) {
          final face = tester.element(
            find.descendant(
              of: themeRow(theme),
              matching: find.byType(GroupThemeMark),
            ),
          );
          expect(
            Theme.of(face).extension<AppColors>(),
            same(GroupThemeColors.of(theme, brightness)),
            reason: '$theme $brightness',
          );
        }
      }
    });

    testWidgets('a screen reader hears each theme\'s name, and which is on', (
      tester,
    ) async {
      final heard = tester.ensureSemantics();
      final world = ThemeWorld(picks: (usuals) => {usuals: GroupTheme.ocean});
      await world.pump(tester);
      await openPicker(tester);
      expect(
        tester.getSemantics(themeRow(GroupTheme.ocean)),
        matchesSemantics(
          label: 'Ocean, on now',
          isButton: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
          hasSelectedState: true,
          isSelected: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
      );
      expect(
        tester.getSemantics(themeRow(GroupTheme.mono)),
        matchesSemantics(
          label: 'Mono',
          isButton: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
          hasSelectedState: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
      );
      heard.dispose();
    });

    testWidgets('under Reduce Motion the look is a plain cut and the check '
        'doesn\'t pop', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final world = ThemeWorld();
      await world.pump(tester);
      await openPicker(tester);
      await tester.tap(themeRow(GroupTheme.forest));
      await tester.pump();
      expect(
        coloursOn(tester, GroupThemeScreen),
        same(GroupThemeColors.forestLight),
      );
      await tester.pump(AppDurations.durationFast * 0.5);
      final pop = tester.widget<Transform>(
        find.descendant(
          of: find.descendant(
            of: themeRow(GroupTheme.forest),
            matching: find.byType(GroupThemeMark),
          ),
          matching: find.byType(Transform),
        ),
      );
      expect(pop.transform, Matrix4.identity());
      await tester.pumpAndSettle();
    });

    testWidgets('it goes back to Group settings when the group\'s Rounds+ '
        'ends', (tester) async {
      final world = ThemeWorld(picks: (usuals) => {usuals: GroupTheme.ocean});
      await world.pump(tester);
      await openPicker(tester);
      world.limits.change(world.usuals, fakeFreeGroupLimits);
      await tester.pumpAndSettle();
      expect(find.byType(GroupThemeScreen), findsNothing);
      expect(find.byType(ManageScreen), findsOneWidget);
      expect(settingsRow(), findsNothing);
    });

    testWidgets('and when a refused save finds the group has a new owner', (
      tester,
    ) async {
      final world = ThemeWorld();
      await world.pump(tester);
      await openPicker(tester);
      world.crew.transferElsewhere(world.usuals, jordan.id);
      world.themes.setError = Exception('RD021');
      await tester.tap(themeRow(GroupTheme.ocean));
      await tester.pumpAndSettle();
      expect(find.byType(GroupThemeScreen), findsNothing);
      expect(tester.widget<AppListRow>(settingsRow()).onTap, isNull);
      expect(coloursOn(tester, ManageScreen), same(AppColors.light));
    });
  });

  testWidgets('Done when 4: a friend\'s phone follows the owner\'s pick '
      'while it is open, with the crossfade', (tester) async {
    final world = ThemeWorld(me: jordan);
    await world.pump(tester);
    expect(coloursOn(tester, ManageScreen), same(AppColors.light));
    world.themes.pickElsewhere(world.usuals, GroupTheme.sunset);
    await tester.pump();
    await tester.pump();
    await tester.pump(AppDurations.durationBase * 0.5);
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(coloursOn(tester, ManageScreen), same(GroupThemeColors.sunsetLight));
    expect(
      find.descendant(of: settingsRow(), matching: find.text('Sunset')),
      findsOneWidget,
    );
  });

  testWidgets('a group joined while the app is open wears its theme at '
      'once', (tester) async {
    final world = ThemeWorld(me: jordan);
    await world.pump(tester);
    expect(coloursOn(tester, ManageScreen), same(AppColors.light));

    // Picked before Jordan was in it, so nothing tells this phone of it.
    final climbers = world.crew.addGroup(
      name: 'Climbers',
      members: [sam.id, jordan.id],
    );
    world.limits.byGroup[climbers] = fakePlusGroupLimits;
    world.themes.picks[climbers] = GroupTheme.ocean;
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ManageScreen)),
    );
    container.read(setupGateProvider.notifier).groupEntered(climbers);
    await tester.pumpAndSettle();
    expect(container.read(shownGroupThemeProvider), GroupTheme.ocean);
  });

  testWidgets('the picks are heard only while the app is in front, and read '
      'again on coming back', (tester) async {
    final world = ThemeWorld(me: jordan);
    await world.pump(tester);
    expect(world.themes.listening, 1);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(world.themes.listening, 0);
    world.themes.picks[world.usuals] = GroupTheme.mono;
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(world.themes.listening, 1);
    expect(coloursOn(tester, ManageScreen), same(GroupThemeColors.monoLight));
  });

  testWidgets('the app opens in the theme the phone kept, before the server '
      'answers', (tester) async {
    final world = ThemeWorld(picks: (usuals) => {usuals: GroupTheme.ocean});
    world.memory.kept = (
      personId: sam.id,
      themes: {world.usuals: GroupTheme.ocean},
    );
    world.themes.readError = Exception('no connection');
    await world.pump(tester);
    expect(coloursOn(tester, ManageScreen), same(GroupThemeColors.oceanLight));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ManageScreen)),
    );
    expect(container.read(shownGroupThemeProvider), GroupTheme.ocean);
  });

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      testWidgets('the row and the picker hold on the ${phone.name} at '
          'text ×$scale', (tester) async {
        final world = ThemeWorld(picks: (usuals) => {usuals: GroupTheme.mono});
        await world.pump(tester, phone: phone, textScale: scale);
        expect(tester.takeException(), isNull);
        await openPicker(tester);
        await tester.scrollUntilVisible(
          onPicker(find.text(strings.groupThemeFoot)),
          phone.size.height / 3,
          scrollable: onPicker(find.byType(Scrollable)).first,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
