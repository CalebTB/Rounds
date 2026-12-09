// Sprint 16, Multiple groups: its "Done when" list, line by line. What only
// a real phone can show is in docs/sprints/sprint-16-phone-steps.md.
//
//   1. switching between two groups; every tab shows only that group
//                                              -> group 1
//   2. close and reopen: back in the last group -> group 2
//   3. one group: the wordmark, no selector     -> group 3, changed by
//      Caleb on Dec 8: the selector shows with one group too
//   4. muting one group stops its pushes only   -> the server decides who is
//      pushed: supabase/tests/notifications_group_test.sql and the send-push
//      function's tests; the mute switch is in test/features/your_groups/;
//      phone step 4
//   5. a push for another group, tapped, opens the app in that group
//                                              -> group 5
//   6. an invite link for a second group adds it, the first stays
//                                              -> group 6
//   7. leaving one group leaves the others alone -> group 7
//   8. a member of one group reads nothing from another
//                                              -> supabase/tests/
//      group_isolation_test.sql and multiple_groups_test.sql; phone step 8
//   9. a new code is 8 characters; a 6-character one sent earlier still joins
//                                              -> group 9 for the app's half;
//      supabase/tests/invite_code_length_test.sql for the server's
//  10. the seven test people on the local stack, each in their own case
//                                              -> supabase/seeds/
//      cases_test.sql via `scripts/seed_cases.sh --check`; phone step 10
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/account_button.dart';
import 'package:rounds/core/links/invite_links.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/group_landing.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/invite_code_text.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/groups/selector/group_selector_menu.dart';
import 'package:rounds/features/groups/selector/group_selector_pill.dart';
import 'package:rounds/features/groups/selector/group_selector_row.dart';
import 'package:rounds/features/manage/manage_leave_row.dart';
import 'package:rounds/features/manage/manage_screen.dart';

import '../core/navigation/group_switch_test.dart' as switching;
import '../features/crew/crew_test_kit.dart' show openInvite;
import '../features/groups/selector/selector_world.dart' as selector;
import '../features/join/join_or_start_test_world.dart' as join;
import '../features/your_groups/your_groups_test_kit.dart' as yours;
import '../support/app_harness.dart';
import '../support/fake_auth.dart';
import '../support/fake_crew_invite_previews.dart';
import '../support/fake_crew_repository.dart';
import '../support/fake_groups_repository.dart';
import '../support/fake_incoming_links.dart';
import '../support/fake_pushes.dart';
import '../support/router_path.dart';

Finder get _pill => find.byType(GroupSelectorPill).hitTestable();

void main() {
  group('1. switching groups, every tab shows only that group', () {
    testWidgets('picking Climbers in the menu puts Climbers on every tab, '
        'and The Usuals on none', (tester) async {
      final world = selector.SelectorWorld(count: 2);
      await world.pump(tester);
      expect(find.text('Friendsgiving').hitTestable(), findsWidgets);

      await selector.openMenu(tester);
      await tester.tap(
        find.ancestor(
          of: find.descendant(
            of: find.byType(GroupSelectorMenu),
            matching: find.text('Climbers'),
          ),
          matching: find.byType(GroupSelectorRow),
        ),
      );
      await tester.pumpAndSettle();

      for (final tab in [0, 1, 2, 3]) {
        await switching.openTab(tester, tab);
        expect(
          find.descendant(of: _pill, matching: find.text('Climbers')),
          findsOneWidget,
          reason: 'tab $tab names Climbers',
        );
        expect(
          find.text('Friendsgiving').hitTestable(),
          findsNothing,
          reason: 'tab $tab shows nothing of The Usuals',
        );
      }
      await switching.openTab(tester, 1);
      expect(find.text('Crag day').hitTestable(), findsWidgets);
    });

    testWidgets('a page deep in the old group does not survive the switch', (
      tester,
    ) async {
      final world = switching.TwoGroups();
      await world.pump(tester);
      final container = switching.containerOf(tester);
      switching
          .routerOf(tester)
          .go(AppRoutes.eventOn(AppRoutes.home, world.dinner));
      await tester.pumpAndSettle();
      expect(find.byType(EventScreen), findsOneWidget);

      selectGroup(container.read, world.climbers);
      await tester.pumpAndSettle();
      await switching.openTab(tester, switching.tabOf(AppRoutes.home));

      expect(routerPath(tester), AppRoutes.home);
      expect(find.byType(EventScreen), findsNothing);
      expect(find.text('Friendsgiving'), findsNothing);
    });
  });

  group('2. closing and reopening comes back to the last group', () {
    testWidgets('a switch is remembered by the next launch', (tester) async {
      final world = switching.TwoGroups();
      await world.pump(tester);
      selectGroup(switching.containerOf(tester).read, world.climbers);
      await tester.pumpAndSettle();

      // The app closes, and opens again on the same phone's store.
      await tester.pumpWidget(const SizedBox());
      await world.pump(tester);

      expect(
        switching.containerOf(tester).read(currentGroupIdProvider),
        world.climbers,
      );
      expect(
        find.descendant(of: _pill, matching: find.text('Climbers')),
        findsOneWidget,
      );
    });

    testWidgets('with nothing remembered it opens in the oldest group', (
      tester,
    ) async {
      final world = switching.TwoGroups();
      await world.pump(tester);
      expect(
        switching.containerOf(tester).read(currentGroupIdProvider),
        world.usuals,
      );
    });

    testWidgets('a remembered group they have left is ignored', (tester) async {
      final world = switching.TwoGroups();
      world.lastGroup.groups[switching.sam.id] = 'left-long-ago';
      await world.pump(tester);
      expect(
        switching.containerOf(tester).read(currentGroupIdProvider),
        world.usuals,
      );
    });
  });

  group('3. one group: the selector, as with more (Caleb, Dec 8)', () {
    testWidgets('Home shows the selector, with the profile circle', (
      tester,
    ) async {
      final world = selector.SelectorWorld(count: 1);
      await world.pump(tester);
      expect(_pill, findsOneWidget);
      expect(find.byType(BrandLockup).hitTestable(), findsNothing);
      expect(find.byType(AccountButton).hitTestable(), findsOneWidget);
    });

    testWidgets('with a second group it is still the selector', (
      tester,
    ) async {
      final world = selector.SelectorWorld(count: 2);
      await world.pump(tester);
      expect(_pill, findsOneWidget);
      expect(find.byType(BrandLockup).hitTestable(), findsNothing);
    });
  });

  group('5. a push for another group, tapped, opens the app in that group', () {
    testWidgets('it selects the group, then opens what the push is about', (
      tester,
    ) async {
      final world = switching.TwoGroups();
      final pushes = FakePushMessages();
      await world.pump(tester, pushes: pushes);
      expect(
        switching.containerOf(tester).read(currentGroupIdProvider),
        world.usuals,
      );

      pushes.tap(
        PushTarget(
          kind: PushKind.reminder,
          eventId: world.crag,
          groupId: world.climbers,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        switching.containerOf(tester).read(currentGroupIdProvider),
        world.climbers,
      );
      expect(find.byType(EventScreen), findsOneWidget);
      expect(find.text('Crag day'), findsWidgets);
      expect(world.lastGroup.groups[switching.sam.id], world.climbers);
    });
  });

  group('6. an invite link for a second group adds it, the first stays', () {
    testWidgets('Join adds Climbers and Sam still has The Usuals', (
      tester,
    ) async {
      final auth = FakeAuth.signedInAs(switching.sam);
      final crew = FakeCrewRepository(caller: () => auth.current?.id);
      final usuals = crew.addGroup(
        name: 'The Usuals',
        members: [switching.sam.id],
      );
      final climbers = crew.addGroup(
        name: 'Climbers',
        members: [switching.jordan.id],
      );
      crew.addInvite(
        climbers,
        'K7Q2XM',
        expiresAt: testToday.add(const Duration(days: 7)),
      );
      final links = FakeIncomingLinks(first: InviteLinks.build('K7Q2XM'));
      await pumpApp(
        tester,
        auth: auth,
        crew: crew,
        groups: FakeGroupsRepository(crew, caller: () => auth.current?.id),
        incomingLinks: links,
        invitePreviews: FakeCrewInvitePreviews(
          crew,
          groupName: 'Climbers',
          inviterName: 'Jordan',
          memberCount: 4,
        ),
      );
      expect(find.text('Join Climbers'), findsOneWidget);

      await tester.tap(find.text('Join Climbers'));
      await tester.pumpAndSettle();

      expect(crew.groupsOf(switching.sam.id), containsAll([usuals, climbers]));
      expect(crew.groupsOf(switching.sam.id), hasLength(2));
      // Two groups now: the selector replaces the wordmark.
      expect(_pill, findsOneWidget);
    });
  });

  group('7. leaving one group leaves the others untouched', () {
    testWidgets('Sam leaves Climbers and keeps The Usuals, with its people', (
      tester,
    ) async {
      final world = yours.TwoGroups();
      await world.pump(tester);
      final container = yours.containerOf(tester);
      selectGroup(container.read, world.climbers);
      await tester.pumpAndSettle();
      await yours.goTo(tester, AppRoutes.groupSettingsOn(AppRoutes.home));

      Finder onManage(Finder f) =>
          find.descendant(of: find.byType(ManageScreen), matching: f);
      await yours.tapAndSettle(tester, onManage(find.byType(ManageLeaveRow)));
      await yours.tapAndSettle(
        tester,
        find.widgetWithText(AppButton, strings.manageLeave).first,
      );

      expect(world.crew.groupsOf(yours.sam.id), [world.usuals]);
      expect(
        world.crew.groupsOf(yours.jordan.id),
        containsAll([world.usuals, world.climbers]),
        reason: 'the others are still in both',
      );
      expect(container.read(currentGroupIdProvider), world.usuals);
    });
  });

  group('9. a new code is 8 characters; an earlier 6-character one joins', () {
    test('an 8-character code reads as two groups of four, a 6 as it is', () {
      expect(InviteCodeText.shown('K7Q2XM4B'), 'K7Q2 XM4B');
      expect(InviteCodeText.shown('K7Q2XM'), 'K7Q2XM');
    });

    testWidgets('Invite shows a live 8-character code as two groups', (
      tester,
    ) async {
      final auth = FakeAuth.signedInAs(switching.sam);
      final crew = FakeCrewRepository(caller: () => auth.current?.id);
      final usuals = crew.addGroup(
        name: 'The Usuals',
        members: [switching.sam.id],
      );
      crew.addInvite(
        usuals,
        'K7Q2XM4B',
        expiresAt: testToday.add(const Duration(days: 7)),
      );
      await pumpApp(tester, auth: auth, crew: crew);
      await openInvite(tester);

      expect(find.text('K7Q2 XM4B'), findsOneWidget);
    });

    testWidgets('a 6-character code typed in Join is accepted, and the app '
        'does not ask for 8', (tester) async {
      final world = await join.openJoin(tester);
      expect(join.liveCode, hasLength(6));

      await join.typeInto(tester, join.codeField, join.liveCode);
      expect(join.buttonOf(tester).onPressed, isNotNull);
      await tester.tap(join.mainButton);
      await tester.pumpAndSettle();

      expect(world.crew.joinedWith, [join.liveCode]);
      expect(world.crew.groupOf(join.taylor.id), world.samsGroup);
    });

    testWidgets('an 8-character code typed with its space is accepted', (
      tester,
    ) async {
      final world = await join.openJoin(tester);
      world.crew.addInvite(
        world.samsGroup,
        'K7Q2XM4B',
        expiresAt: testToday.add(const Duration(days: 7)),
      );
      await join.typeInto(tester, join.codeField, 'K7Q2 XM4B');
      expect(join.buttonOf(tester).onPressed, isNotNull);
      await tester.tap(join.mainButton);
      await tester.pumpAndSettle();
      expect(world.crew.groupOf(join.taylor.id), world.samsGroup);
    });
  });
}
