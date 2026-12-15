// The Crew tab (MvpCrew, MvpCrewSolo): the group card with Invite, then
// the birthdays and everyone, you first; Group settings and a friend's
// profile from it (Sprint 8); the just-you state; and its loading, failed
// and refreshing states (Sprint 1 entry, set 6 notes, decision 12).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_birthdays.dart';
import 'package:rounds/features/crew/crew_chat_card.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/crew/invite_screen.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/member/member_screen.dart';
import 'package:rounds/features/you/you_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/router_path.dart';
import 'crew_test_kit.dart';

final sam = testPeople[0];
final jordan = testPeople[1];

/// Sam's group of [members], Sam first and so its owner.
({FakeAuth auth, FakeCrewRepository crew, String groupId}) samsGroup(
  List<String> members, {
  Map<String, FakePerson>? people,
}) {
  final auth = FakeAuth.signedInAs(sam);
  final crew = FakeCrewRepository(
    caller: () => auth.current?.id,
    people: people,
  );
  final groupId = crew.addGroup(
    name: 'The Usuals',
    members: [sam.id, ...members],
  );
  return (auth: auth, crew: crew, groupId: groupId);
}

void main() {
  group('MvpCrew', () {
    testWidgets('the card names the group and counts everyone, with the '
        'coral Invite', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
      await openCrew(tester);

      final card = onCrew(find.byType(GroupCard));
      expect(
        find.descendant(of: card, matching: find.text('The Usuals')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.text(strings.crewMemberCount(7)),
        ),
        findsOneWidget,
      );
      expect(strings.crewMemberCount(7), '7 members');
      final invite = tester.widget<AppButton>(
        find.descendant(of: card, matching: button(strings.crewInvite)),
      );
      expect(invite.tone, AppButtonTone.accent);
      expect(invite.icon, AppIcons.plus);
    });

    testWidgets('you come first as "You", then everyone by first name, each '
        'with their birthday and no year', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
      await openCrew(tester);

      expect(onCrew(find.text(strings.crewMembersHeading)), findsOneWidget);
      expect(rowTitles(tester), [
        strings.crewYou,
        'Alex',
        'Casey',
        'Morgan',
        'Riley',
        'Sam',
        'Taylor',
      ]);
      // fakePeople: the nth test person is born on month n, day 9 + n.
      expect(
        find.descendant(
          of: rowFor(strings.crewYou),
          matching: find.text('Birthday Feb 11'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: rowFor('Sam'),
          matching: find.text('Birthday Jan 10'),
        ),
        findsOneWidget,
      );
      // Your row shows your own initial.
      expect(
        tester
            .widget<AppAvatar>(
              find.descendant(
                of: rowFor(strings.crewYou),
                matching: find.byType(AppAvatar),
              ),
            )
            .name,
        'Jordan',
      );
    });

    testWidgets('the owner carries the Owner chip, and only the owner', (
      tester,
    ) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
      await openCrew(tester);

      final chip = find.widgetWithText(AppChip, strings.crewOwner);
      expect(chip, findsOneWidget);
      expect(
        find.descendant(of: rowFor('Sam'), matching: chip),
        findsOneWidget,
      );
      expect(tester.widget<AppChip>(chip).compact, isTrue);
      expect(tester.widget<AppChip>(chip).tone, AppChipTone.neutral);
    });

    testWidgets('each member has their own colour, the same in every group', (
      tester,
    ) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
      await openCrew(tester);

      AvatarColor colourOf(String title) => tester
          .widget<AppAvatar>(
            find.descendant(
              of: rowFor(title),
              matching: find.byType(AppAvatar),
            ),
          )
          .color;
      expect(colourOf('Sam'), AvatarColor.forPerson(sam.id));
      expect(colourOf(strings.crewYou), AvatarColor.forPerson(jordan.id));
      expect(colourOf('Taylor'), AvatarColor.forPerson(testPeople[6].id));
    });

    testWidgets('a friend\'s row ends in the chevron and opens their '
        'profile in the Crew tab, keeping the tab bar; back returns to Crew', (
      tester,
    ) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
      await openCrew(tester);

      // Every row, yours too: it opens Your profile (Sprint 11).
      expect(
        find.descendant(
          of: rowFor('Alex'),
          matching: find.byType(AppRowChevron),
        ),
        findsOneWidget,
      );
      expect(onCrew(find.byType(AppRowChevron)), findsNWidgets(7));
      await tester.ensureVisible(rowFor('Alex'));
      await tester.pumpAndSettle();
      // On the name, where a tap lands on the row itself.
      await tester.tap(
        find.descendant(of: rowFor('Alex'), matching: find.text('Alex')),
      );
      await tester.pumpAndSettle();
      final profile = tester.widget<MemberScreen>(find.byType(MemberScreen));
      expect(profile.personId, testPeople[2].id);
      expect(find.byType(AppTabBar).hitTestable(), findsOneWidget);
      expect(routerPath(tester), AppRoutes.crewMember(testPeople[2].id));

      GoRouter.of(tester.element(find.byType(AppTabBar))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(MemberScreen), findsNothing);
      expect(find.byType(CrewScreen).hitTestable(), findsOneWidget);
    });

    testWidgets('your own row ends in the chevron and opens Your profile '
        'in the Crew tab (Sprint 11)', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
      await openCrew(tester);

      expect(
        find.descendant(
          of: rowFor(strings.crewYou),
          matching: find.byType(AppRowChevron),
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(rowFor(strings.crewYou));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: rowFor(strings.crewYou),
          matching: find.text(strings.crewYou),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(YouScreen), findsOneWidget);
      expect(find.byType(MemberScreen), findsNothing);
      expect(routerPath(tester), AppRoutes.youOn(AppRoutes.crew));
    });

    testWidgets('Group settings sits in the top bar, as MvpCrew draws it, '
        'and opens Group settings in the Crew tab', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
      await openCrew(tester);

      final bar = find.descendant(
        of: find.byType(CrewScreen),
        matching: find.byType(AppTopBar),
      );
      final settings = find.descendant(
        of: bar,
        matching: find.byType(AppIconButton),
      );
      expect(settings, findsOneWidget);
      final button = tester.widget<AppIconButton>(settings);
      expect(button.icon, AppIcons.settings);
      expect(button.semanticLabel, strings.manageOpenLabel);

      await tester.tap(settings);
      await tester.pumpAndSettle();
      expect(find.byType(ManageScreen), findsOneWidget);
      expect(find.byType(AppTabBar).hitTestable(), findsOneWidget);
      expect(routerPath(tester), AppRoutes.crewManage);
    });

    testWidgets('the sections in order: the card, the crew chat, Birthdays, '
        'Circles, then Members (V2CircleCrew, V2CrewChatCard)', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
      await openCrew(tester);

      final headings = onCrew(find.byType(AppSectionHeading));
      expect(
        [
          for (final heading in tester.widgetList<AppSectionHeading>(headings))
            heading.text,
        ],
        [
          strings.birthdaysHeading,
          strings.circlesHeading,
          strings.crewMembersHeading,
        ],
      );
      // The crew chat's card sits between the group's card and Birthdays
      // (V2CrewChatCard, chat piece 2).
      expect(
        tester.getTopLeft(onCrew(find.byType(CrewChatCard))).dy,
        tester.getBottomLeft(onCrew(find.byType(GroupCard))).dy,
      );
      expect(
        tester.getTopLeft(headings.first).dy,
        tester.getBottomLeft(onCrew(find.byType(CrewChatCard))).dy,
      );
      expect(
        tester.getBottomLeft(onCrew(find.byType(CrewBirthdays))).dy,
        lessThanOrEqualTo(
          tester.getTopLeft(onCrew(find.byType(AppListGroup))).dy,
        ),
      );
    });

    testWidgets('Invite pushes Invite to group, keeping the tab bar, and back '
        'returns to Crew', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
      await openCrew(tester);

      await tester.tap(button(strings.crewInvite));
      await tester.pumpAndSettle();
      expect(find.byType(InviteScreen).hitTestable(), findsOneWidget);
      expect(find.byType(AppTabBar).hitTestable(), findsOneWidget);
      expect(topBarText(strings.tabCrew).hitTestable(), findsOneWidget);

      await tester.tap(topBarText(strings.tabCrew));
      await tester.pumpAndSettle();
      expect(find.byType(InviteScreen), findsNothing);
      expect(find.byType(CrewScreen).hitTestable(), findsOneWidget);
    });

    testWidgets('a Feb 29 birthday stays Feb 29', (tester) async {
      final world = samsGroup(
        ['leap'],
        people: {
          ...fakePeople,
          'leap': (firstName: 'Leah', birthMonth: 2, birthDay: 29),
        },
      );
      await pumpApp(tester, auth: world.auth, crew: world.crew);
      await openCrew(tester);

      expect(
        find.descendant(
          of: rowFor('Leah'),
          matching: find.text('Birthday Feb 29'),
        ),
        findsOneWidget,
      );
    });
  });

  group('MvpCrewSolo', () {
    testWidgets('just you: the card says so, your row with Owner, then the '
        'empty state with Invite friends', (tester) async {
      final world = samsGroup([]);
      await pumpApp(tester, auth: world.auth, crew: world.crew);
      await openCrew(tester);

      expect(onCrew(find.text(strings.crewMemberCount(1))), findsOneWidget);
      expect(strings.crewMemberCount(1), 'Just you so far');
      expect(rowTitles(tester), [strings.crewYou]);
      // No birthdays to count down to but your own: MvpCrewSolo has none.
      expect(onCrew(find.byType(CrewBirthdays)), findsNothing);
      expect(onCrew(find.text(strings.birthdaysHeading)), findsNothing);
      expect(
        find.descendant(
          of: rowFor(strings.crewYou),
          matching: find.widgetWithText(AppChip, strings.crewOwner),
        ),
        findsOneWidget,
      );
      final empty = onCrew(find.byType(EmptyState));
      expect(empty, findsOneWidget);
      expect(
        find.descendant(of: empty, matching: find.text(strings.crewSoloTitle)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: empty,
          matching: find.text(strings.crewSoloMessage),
        ),
        findsOneWidget,
      );
      // It sits under the list, with the board's spacing: nothing above,
      // space-6 at the sides and below (MvpCrewSolo), not the full
      // screen's space-8.
      expect(
        tester.getTopLeft(empty).dy,
        greaterThan(tester.getBottomLeft(onCrew(find.byType(AppListGroup))).dy),
      );
      expect(
        tester.widget<EmptyState>(empty).padding,
        const EdgeInsets.fromLTRB(
          AppSpacing.space6,
          0,
          AppSpacing.space6,
          AppSpacing.space6,
        ),
      );
    });

    testWidgets('Invite friends opens Invite to group', (tester) async {
      final world = samsGroup([]);
      await pumpApp(tester, auth: world.auth, crew: world.crew);
      await openCrew(tester);

      await tester.tap(button(strings.crewSoloAction));
      await tester.pumpAndSettle();
      expect(find.byType(InviteScreen).hitTestable(), findsOneWidget);
      expect(find.byType(AppTabBar).hitTestable(), findsOneWidget);
    });

    testWidgets('with friends in, the empty state goes', (tester) async {
      final world = samsGroup([jordan.id]);
      await pumpApp(tester, auth: world.auth, crew: world.crew);
      await openCrew(tester);
      expect(onCrew(find.byType(EmptyState)), findsNothing);
      expect(onCrew(find.text(strings.crewMemberCount(2))), findsOneWidget);
    });
  });

  group('loading', () {
    testWidgets('the first load shows the skeleton, only after the quiet '
        'wait, then the list', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final crew = HeldCrew.usuals(caller: () => auth.current?.id)
        ..groupHold = Completer();
      await pumpApp(tester, auth: auth, crew: crew, settle: false);
      await pumpToTabs(tester);
      await tester.tap(tabBarLabel(strings.tabCrew));
      await tester.pump();

      final skeleton = find.descendant(
        of: find.byType(CrewScreen),
        matching: onCrew(find.byType(SkeletonRow)),
      );
      expect(skeleton, findsWidgets);
      expect(shown(tester, skeleton), isFalse, reason: 'quiet at first');

      await tester.pump(LoadingTiming.quietFor);
      await tester.pump(AppDurations.durationFast);
      expect(shown(tester, skeleton), isTrue);
      expect(onCrew(find.byType(GroupCard)), findsNothing);

      crew.groupHold!.complete();
      await tester.pumpAndSettle();
      expect(onCrew(find.byType(SkeletonRow)), findsNothing);
      expect(onCrew(find.byType(GroupCard)), findsOneWidget);
      expect(rowTitles(tester).first, strings.crewYou);
    });

    testWidgets('a load that runs past 10 seconds gives way to Try again', (
      tester,
    ) async {
      final auth = FakeAuth.signedInAs(sam);
      final crew = HeldCrew.usuals(caller: () => auth.current?.id)
        ..groupHold = Completer();
      await pumpApp(tester, auth: auth, crew: crew, settle: false);
      await pumpToTabs(tester);
      await tester.tap(tabBarLabel(strings.tabCrew));
      await tester.pump();

      await tester.pump(LoadingTiming.giveUpAfter);
      await tester.pump(AppDurations.durationFast);
      expect(
        onCrew(find.text(strings.crewLoadFailedTitle)).hitTestable(),
        findsOneWidget,
      );

      crew.groupHold!.complete();
      await tester.tap(button(strings.errorStateTryAgain));
      await tester.pumpAndSettle();
      expect(onCrew(find.byType(GroupCard)), findsOneWidget);
    });
  });

  group('couldn\'t load', () {
    testWidgets('a failed first load shows the error state, and Try again '
        'loads the crew', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final crew = FakeCrewRepository.allInOneGroup(
        caller: () => auth.current?.id,
      )..groupError = Exception('offline');
      await pumpApp(tester, auth: auth, crew: crew);
      await openCrew(tester);

      final error = find.descendant(
        of: find.byType(CrewScreen),
        matching: onCrew(find.byType(ErrorState)),
      );
      expect(error, findsOneWidget);
      expect(onCrew(find.text(strings.crewLoadFailedTitle)), findsOneWidget);
      expect(onCrew(find.text(strings.crewLoadFailedMessage)), findsOneWidget);
      expect(onCrew(find.byType(GroupCard)), findsNothing);

      crew.groupError = null;
      await tester.tap(
        find.descendant(
          of: error,
          matching: button(strings.errorStateTryAgain),
        ),
      );
      await tester.pumpAndSettle();
      expect(error, findsNothing);
      expect(onCrew(find.byType(GroupCard)), findsOneWidget);
    });

    testWidgets('while Try again runs, its button says so', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final crew = HeldCrew.usuals(caller: () => auth.current?.id)
        ..groupError = Exception('offline');
      await pumpApp(tester, auth: auth, crew: crew);
      await openCrew(tester);

      crew
        ..groupError = null
        ..groupHold = Completer();
      await tester.tap(button(strings.errorStateTryAgain));
      await tester.pump();
      final retry = tester.widget<AppButton>(
        button(strings.errorStateTryAgain),
      );
      expect(retry.loading, isTrue);

      crew.groupHold!.complete();
      await tester.pumpAndSettle();
      expect(onCrew(find.byType(GroupCard)), findsOneWidget);
    });
  });

  group('pull to refresh', () {
    testWidgets('a pull down shows a friend who joined since', (tester) async {
      final world = samsGroup([jordan.id]);
      await pumpApp(tester, auth: world.auth, crew: world.crew);
      await openCrew(tester);
      expect(onCrew(find.byType(AppRefresh)), findsOneWidget);
      expect(rowTitles(tester), [strings.crewYou, 'Jordan']);

      world.crew.addMember(world.groupId, testPeople[2].id);
      await pullDown(tester);
      await tester.pumpAndSettle();
      expect(rowTitles(tester), [strings.crewYou, 'Alex', 'Jordan']);
      expect(onCrew(find.text(strings.crewMemberCount(3))), findsOneWidget);
    });

    testWidgets('a failed pull down keeps the list and says so in a toast', (
      tester,
    ) async {
      final world = samsGroup([jordan.id]);
      await pumpApp(tester, auth: world.auth, crew: world.crew);
      await openCrew(tester);

      world.crew.groupError = Exception('offline');
      await pullDown(tester);
      await tester.pumpAndSettle();
      expect(find.text(strings.refreshFailed).hitTestable(), findsOneWidget);
      expect(rowTitles(tester), [strings.crewYou, 'Jordan']);
      expect(onCrew(find.byType(ErrorState)), findsNothing);
      expect(world.crew.groupReads, greaterThanOrEqualTo(2));
    });

    testWidgets('a pull down that never answers gives up after 10 seconds, '
        'keeps the list and says so in a toast, as on Home', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final crew = HeldCrew.usuals(caller: () => auth.current?.id);
      await pumpApp(tester, auth: auth, crew: crew);
      await openCrew(tester);

      crew.groupHold = Completer();
      await pullDown(tester);
      await tester.pump(LoadingTiming.giveUpAfter);
      await tester.pumpAndSettle();
      expect(find.text(strings.refreshFailed).hitTestable(), findsOneWidget);
      expect(onCrew(find.byType(GroupCard)), findsOneWidget);
      expect(rowTitles(tester).first, strings.crewYou);
      crew.groupHold!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('on the error state a pull down tries again, as on Home', (
      tester,
    ) async {
      final auth = FakeAuth.signedInAs(sam);
      final crew = FakeCrewRepository.allInOneGroup(
        caller: () => auth.current?.id,
      )..groupError = Exception('offline');
      await pumpApp(tester, auth: auth, crew: crew);
      await openCrew(tester);
      expect(onCrew(find.byType(ErrorState)), findsOneWidget);
      expect(onCrew(find.byType(AppRefresh)), findsOneWidget);

      crew.groupError = null;
      await pullDown(tester);
      await tester.pumpAndSettle();
      expect(onCrew(find.byType(ErrorState)), findsNothing);
      expect(onCrew(find.byType(GroupCard)), findsOneWidget);
      expect(find.text(strings.refreshFailed), findsNothing);
    });
  });

  group('long content', () {
    /// Sam's group with 24 friends.
    ({FakeAuth auth, FakeCrewRepository crew, String groupId}) bigGroup() {
      final friends = {
        for (var i = 0; i < 24; i++)
          'friend-$i': (
            firstName: 'Friend ${String.fromCharCode(65 + i)}',
            birthMonth: i % 12 + 1,
            birthDay: i + 1,
          ),
      };
      return samsGroup(
        friends.keys.toList(),
        people: {...fakePeople, ...friends},
      );
    }

    testWidgets('a long list scrolls under the pinned title, to its last row', (
      tester,
    ) async {
      final world = bigGroup();
      await pumpApp(
        tester,
        auth: world.auth,
        crew: world.crew,
        phone: smallestPhone,
      );
      await openCrew(tester);
      final title = topBarText(strings.tabCrew);
      final titleAt = tester.getRect(title);
      final barBottom = tester
          .getBottomLeft(
            find.descendant(
              of: find.byType(CrewScreen),
              matching: find.byType(AppTopBar),
            ),
          )
          .dy;

      await tester.dragUntilVisible(
        rowFor('Friend X'),
        onCrew(find.byType(CustomScrollView)),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(title), titleAt, reason: 'the title stays put');
      expect(
        tester.getTopLeft(onCrew(find.byType(GroupCard))).dy,
        lessThan(barBottom),
        reason: 'the card went up under the bar',
      );
      expect(rowFor('Friend X').hitTestable(), findsOneWidget);
    });

    testWidgets('tapping Crew again takes the list back to the top', (
      tester,
    ) async {
      final world = bigGroup();
      await pumpApp(
        tester,
        auth: world.auth,
        crew: world.crew,
        phone: smallestPhone,
      );
      await openCrew(tester);
      await tester.drag(
        onCrew(find.byType(CustomScrollView)),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      expect(onCrew(find.byType(GroupCard)).hitTestable(), findsNothing);

      await tester.tap(tabBarLabel(strings.tabCrew));
      await tester.pumpAndSettle();
      expect(onCrew(find.byType(GroupCard)).hitTestable(), findsOneWidget);
    });
  });
}
