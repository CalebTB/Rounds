// The group selector (Sprint 16, V2SelectorHome, V2SelectorOpen, Motion
// 18): shown in every tab's top bar whenever you have a group, one
// included (Caleb, Dec 8: its Start or join a group is the way to a
// second); its menu lists the groups with their next event, a count and
// the current one marked; picking one switches every tab to it; Start or
// join a group opens its screen; offline the saved list opens.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/account_button.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/groups/my_groups.dart';
import 'package:rounds/features/groups/selector/group_selector_menu.dart';
import 'package:rounds/features/groups/selector/group_selector_row.dart';

import '../../../support/app_harness.dart';
import '../../../support/router_path.dart';
import 'selector_world.dart';

Future<void> openTab(WidgetTester tester, int index) async {
  tester
      .widget<StatefulNavigationShell>(find.byType(StatefulNavigationShell))
      .goBranch(index);
  await tester.pumpAndSettle();
}

Finder rowOf(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(GroupSelectorRow));

void main() {
  testWidgets('with one group, every tab shows the selector, and its menu '
      'offers Start or join a group', (tester) async {
    final world = SelectorWorld(count: 1);
    await world.pump(tester);
    expect(pill, findsOneWidget);
    expect(find.byType(BrandLockup).hitTestable(), findsNothing);
    for (final tab in [1, 2, 3]) {
      await openTab(tester, tab);
      expect(pill, findsOneWidget, reason: 'tab $tab');
    }
    await openTab(tester, 0);
    await tester.tap(pill);
    await tester.pumpAndSettle();
    expect(find.byType(GroupSelectorRow), findsOneWidget);
    expect(find.text(strings.groupSelectorStartOrJoin), findsOneWidget);
  });

  testWidgets('with two groups, every tab shows the selector and keeps the '
      'profile circle', (tester) async {
    final world = SelectorWorld(count: 2);
    await world.pump(tester);
    expect(pill, findsOneWidget);
    expect(find.byType(BrandLockup).hitTestable(), findsNothing);
    expect(
      find.descendant(of: pill, matching: find.text('The Usuals')),
      findsOneWidget,
    );
    for (final tab in [1, 2, 3]) {
      await openTab(tester, tab);
      expect(pill, findsOneWidget, reason: 'tab $tab');
      expect(find.byType(AccountButton).hitTestable(), findsOneWidget);
    }
  });

  testWidgets('the menu text sits under a Material, so it never takes the '
      'debug underline', (tester) async {
    final world = SelectorWorld();
    await world.pump(tester);
    await openMenu(tester);
    final label = find.text(strings.groupSelectorYourGroups.toUpperCase());
    expect(
      find.ancestor(of: label, matching: find.byType(Material)),
      findsWidgets,
    );
    final style = DefaultTextStyle.of(tester.element(label)).style;
    expect(style.decoration, isNot(TextDecoration.underline));
  });

  testWidgets('the menu lists the groups, their next event, the count and '
      'the current one', (tester) async {
    final world = SelectorWorld();
    await world.pump(tester);
    await openMenu(tester);
    expect(
      inMenu(find.text(strings.groupSelectorYourGroups.toUpperCase())),
      findsOneWidget,
    );
    expect(find.byType(GroupSelectorRow), findsNWidgets(3));
    expect(
      find.descendant(
        of: rowOf('The Usuals'),
        matching: textStarting('Next: Friendsgiving · '),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: rowOf('Roommates'),
        matching: find.text(strings.groupSelectorNothingPlanned),
      ),
      findsOneWidget,
    );
    // The count, on Climbers only.
    expect(
      find.descendant(of: rowOf('Climbers'), matching: find.byType(AppChip)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: rowOf('The Usuals'), matching: find.byType(AppChip)),
      findsNothing,
    );
    // The tick, on the current group only.
    bool ticked(String name) => find
        .descendant(of: rowOf(name), matching: find.byType(AppIcon))
        .evaluate()
        .any((e) => (e.widget as AppIcon).icon == AppIcons.check);
    expect(ticked('The Usuals'), isTrue);
    expect(ticked('Climbers'), isFalse);
    // No One-offs (Sprint 17).
    expect(find.textContaining('One-offs'), findsNothing);
  });

  testWidgets('picking a group switches every tab to it', (tester) async {
    final world = SelectorWorld();
    await world.pump(tester);
    await openMenu(tester);
    await tester.tap(rowOf('Climbers'));
    await tester.pumpAndSettle();
    expect(find.byType(GroupSelectorMenu), findsNothing);
    expect(containerOf(tester).read(currentGroupIdProvider), world.climbers);
    expect(
      find.descendant(of: pill, matching: find.text('Climbers')),
      findsOneWidget,
    );
    await openTab(tester, 1);
    expect(find.text('Crag day').hitTestable(), findsWidgets);
    expect(find.text('Friendsgiving').hitTestable(), findsNothing);
    await openTab(tester, 2);
    expect(
      find.descendant(of: pill, matching: find.text('Climbers')),
      findsOneWidget,
    );
  });

  testWidgets('picking the current group only closes the menu', (tester) async {
    final world = SelectorWorld();
    await world.pump(tester);
    await openMenu(tester);
    await tester.tap(rowOf('The Usuals'));
    await tester.pumpAndSettle();
    expect(find.byType(GroupSelectorMenu), findsNothing);
    expect(containerOf(tester).read(currentGroupIdProvider), world.usuals);
  });

  testWidgets('a tap on the scrim closes the menu', (tester) async {
    final world = SelectorWorld();
    await world.pump(tester);
    await openMenu(tester);
    await tester.tapAt(
      tester.getBottomLeft(find.byType(Scaffold).first) + const Offset(4, -4),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GroupSelectorMenu), findsNothing);
  });

  testWidgets('Start or join a group opens its screen', (tester) async {
    final world = SelectorWorld();
    await world.pump(tester);
    await openMenu(tester);
    await tester.tap(inMenu(find.text(strings.groupSelectorStartOrJoin)));
    await tester.pumpAndSettle();
    expect(find.byType(GroupSelectorMenu), findsNothing);
    expect(routerPath(tester), AppRoutes.groupAdd);
  });

  testWidgets('offline, the selector opens with the saved list', (
    tester,
  ) async {
    final world = SelectorWorld();
    await world.pump(tester);
    final saved = await world.groups.myGroups();
    world.savedGroups.lists[sam.id] = saved;
    world.groups.failure = Exception('offline');
    world.online.online = false;
    containerOf(tester).invalidate(myGroupsProvider);
    await tester.pumpAndSettle();
    expect(pill, findsOneWidget);
    await openMenu(tester);
    expect(find.byType(GroupSelectorRow), findsNWidgets(3));
  });

  testWidgets('with Reduce Motion on, the menu and the new Home only fade', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final world = SelectorWorld();
    await world.pump(tester);
    await tester.tap(pill);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // Part way in: faded, not moved.
    final card = find.byType(GroupSelectorMenu);
    final translate = tester.widget<Transform>(
      find.ancestor(of: card, matching: find.byType(Transform)).first,
    );
    expect(translate.transform.getTranslation().y, 0);
    final opacity = tester.widget<Opacity>(
      find.ancestor(of: card, matching: find.byType(Opacity)).first,
    );
    expect(opacity.opacity, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    await tester.tap(rowOf('Climbers'));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(currentGroupIdProvider), world.climbers);
    expect(tester.takeException(), isNull);
  });
}
