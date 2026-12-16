// Several groups (Sprint 16): Your profile counts them and opens Your
// groups (V2You); Your groups lists every group and switches to the one
// tapped, landing on its Group settings (V2YouGroups); Group settings has
// Mute this group for the owner and a member (V2ManageMute); and leaving one
// group lands in the next.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/app_tabs.dart';
import 'package:rounds/core/navigation/group_landing.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/manage/manage_leave_row.dart';
import 'package:rounds/features/manage/manage_mute_row.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/you/you_screen.dart';
import 'package:rounds/features/your_groups/your_group_card.dart';
import 'package:rounds/features/your_groups/your_groups_screen.dart';

import '../../support/app_harness.dart';
import '../../support/router_path.dart';
import 'your_groups_test_kit.dart';

Finder onYou(Finder finder) =>
    find.descendant(of: find.byType(YouScreen), matching: finder);

Finder onManage(Finder finder) =>
    find.descendant(of: find.byType(ManageScreen), matching: finder);

Finder card(String name) => find.widgetWithText(YourGroupCard, name);

Finder muteSwitchFinder() => onManage(
  find.descendant(
    of: find.byType(ManageMuteRow),
    matching: find.byType(AppSwitch),
  ),
);

AppSwitch muteSwitch(WidgetTester tester) =>
    tester.widget<AppSwitch>(muteSwitchFinder());

void main() {
  group('Your profile', () {
    testWidgets('in two groups, it says so and its Your groups row names '
        'them, oldest joined first', (tester) async {
      final world = TwoGroups();
      await world.pump(tester);
      await goTo(tester, AppRoutes.youOn(AppRoutes.home));

      expect(onYou(find.text(strings.yourGroupsIn(2))), findsOneWidget);
      final row = onYou(
        find.widgetWithText(AppListRow, strings.yourGroupsTitle),
      );
      expect(
        tester.widget<AppListRow>(row).subtitle,
        'The Usuals and Climbers',
      );
      // The rows to the group and to Settings stay.
      expect(onYou(find.text('The Usuals')), findsOneWidget);
      expect(onYou(find.text(strings.youSettings)), findsOneWidget);

      await tapAndSettle(tester, row);
      expect(routerPath(tester), yourGroupsOnHome);
      expect(find.byType(YourGroupsScreen), findsOneWidget);
    });

    testWidgets('in one group, the line under your name is "In The Usuals"', (
      tester,
    ) async {
      final world = TwoGroups();
      world.crew.removeElsewhere(world.climbers, sam.id, heard: false);
      await world.pump(tester);
      await goTo(tester, AppRoutes.youOn(AppRoutes.home));

      expect(onYou(find.text(strings.memberOwnerOf('The Usuals'))), findsOne);
      expect(onYou(find.text(strings.yourGroupsIn(1))), findsNothing);
    });
  });

  group('Your groups', () {
    testWidgets('one card each, with who owns it, and Muted on a muted one', (
      tester,
    ) async {
      final world = TwoGroups();
      world.groups.muted[sam.id] = {world.climbers};
      await world.pump(tester);
      await goTo(tester, yourGroupsOnHome);

      expect(find.text(strings.yourGroupsTitle), findsWidgets);
      expect(find.text(strings.yourGroupsIntro), findsOneWidget);
      final names = [
        for (final c in tester.widgetList<YourGroupCard>(
          find.byType(YourGroupCard),
        ))
          c.group.name,
      ];
      expect(names, ['The Usuals', 'Climbers']);
      expect(
        find.descendant(
          of: card('The Usuals'),
          matching: find.text(strings.youGroupLineYours(3)),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card('Climbers'),
          matching: find.text(strings.youGroupLine(2, 'Jordan')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card('Climbers'),
          matching: find.text(strings.yourGroupsMuted),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card('The Usuals'),
          matching: find.text(strings.yourGroupsMuted),
        ),
        findsNothing,
      );
    });

    testWidgets('tapping another group opens its Group settings over Your '
        'groups, without switching to it (Caleb, Sprint 16)', (tester) async {
      final world = TwoGroups();
      await world.pump(tester);
      await goTo(tester, yourGroupsOnHome);

      await tapAndSettle(tester, card('Climbers'));

      final container = containerOf(tester);
      expect(container.read(currentGroupIdProvider), world.usuals);
      expect(
        routerPath(tester),
        AppRoutes.youGroupManageOn(AppRoutes.home, world.climbers),
      );
      expect(onManage(find.text('Climbers')), findsWidgets);

      // Back returns to Your groups, still in The Usuals.
      routerOf(tester).pop();
      await tester.pumpAndSettle();
      expect(routerPath(tester), yourGroupsOnHome);
      expect(container.read(currentGroupIdProvider), world.usuals);
    });

    testWidgets('tapping the selected group opens its Group settings the '
        'same way', (tester) async {
      final world = TwoGroups();
      await world.pump(tester);
      await goTo(tester, yourGroupsOnHome);

      await tapAndSettle(tester, card('The Usuals'));

      expect(containerOf(tester).read(currentGroupIdProvider), world.usuals);
      expect(
        routerPath(tester),
        AppRoutes.youGroupManageOn(AppRoutes.home, world.usuals),
      );
    });

    testWidgets('opens over Your profile in every tab', (tester) async {
      final world = TwoGroups();
      await world.pump(tester);
      for (final tab in appTabs) {
        await goTo(tester, AppRoutes.youGroupsOn(tab.path));
        expect(routerPath(tester), AppRoutes.youGroupsOn(tab.path));
        // Each tab keeps its own stack, so the one shown is the one hit.
        expect(
          find.text(strings.yourGroupsIntro).hitTestable(),
          findsOneWidget,
        );
      }
    });
  });

  group('Mute this group', () {
    testWidgets('the owner has it, above Leave group', (tester) async {
      final world = TwoGroups();
      await world.pump(tester);
      await goTo(tester, AppRoutes.groupSettingsOn(AppRoutes.home));

      expect(onManage(find.text(strings.manageMuteTitle)), findsOneWidget);
      expect(
        onManage(find.text(strings.manageMuteDetail('The Usuals'))),
        findsOneWidget,
      );
      expect(muteSwitch(tester).value, isFalse);
    });

    testWidgets('a member has it, above Leave group, and it mutes at once', (
      tester,
    ) async {
      final world = TwoGroups();
      await world.pump(tester);
      selectGroup(containerOf(tester).read, world.climbers);
      await tester.pumpAndSettle();
      await goTo(tester, AppRoutes.groupSettingsOn(AppRoutes.home));

      expect(onManage(find.byType(ManageLeaveRow)), findsOneWidget);
      expect(
        tester.getTopLeft(onManage(find.byType(ManageMuteRow))).dy,
        lessThan(tester.getTopLeft(onManage(find.byType(ManageLeaveRow))).dy),
      );
      await tapAndSettle(tester, muteSwitchFinder());

      expect(world.groups.mutes.last, (groupId: world.climbers, muted: true));
      expect(muteSwitch(tester).value, isTrue);
      expect(world.groups.muted[sam.id], {world.climbers});
    });

    testWidgets('not saved: the switch goes back and a toast says so, and '
        'Retry saves it', (tester) async {
      final world = TwoGroups();
      await world.pump(tester);
      await goTo(tester, AppRoutes.groupSettingsOn(AppRoutes.home));
      world.groups.muteFailure = Exception('offline');

      await tapAndSettle(tester, muteSwitchFinder());

      expect(muteSwitch(tester).value, isFalse);
      expect(find.text(strings.manageMuteFailed), findsOneWidget);

      world.groups.muteFailure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(muteSwitch(tester).value, isTrue);
      expect(world.groups.muted[sam.id], {world.usuals});
    });
  });

  testWidgets('leaving a group with another left lands in that one', (
    tester,
  ) async {
    final world = TwoGroups();
    await world.pump(tester);
    final container = containerOf(tester);
    selectGroup(container.read, world.climbers);
    await tester.pumpAndSettle();
    await goTo(tester, AppRoutes.groupSettingsOn(AppRoutes.home));

    await tapAndSettle(tester, onManage(find.byType(ManageLeaveRow)));
    await tapAndSettle(
      tester,
      find.widgetWithText(AppButton, strings.manageLeave).first,
    );

    expect(container.read(currentGroupIdProvider), world.usuals);
    expect(routerPath(tester), AppRoutes.home);
    expect(world.crew.groupsOf(sam.id), [world.usuals]);
  });

  testWidgets('leaving another group from Your groups goes back to the list '
      'and keeps the group you are in', (tester) async {
    final world = TwoGroups();
    await world.pump(tester);
    final container = containerOf(tester);
    await goTo(tester, yourGroupsOnHome);
    await tapAndSettle(tester, card('Climbers'));

    await tapAndSettle(tester, onManage(find.byType(ManageLeaveRow)));
    await tapAndSettle(
      tester,
      find.widgetWithText(AppButton, strings.manageLeave).first,
    );

    expect(container.read(currentGroupIdProvider), world.usuals);
    expect(routerPath(tester), yourGroupsOnHome);
    expect(world.crew.groupsOf(sam.id), [world.usuals]);
  });
}
