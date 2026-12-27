// Group settings for the owner (MvpManage, MvpManagePhoto) and for a
// member (MvpManageMember): which rows each sees, what each says, and back
// to Crew with the tab bar kept.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/manage/manage_leave_row.dart';
import 'package:rounds/features/manage/manage_off_row.dart';
import 'package:rounds/features/manage/manage_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/router_path.dart';
import 'manage_test_kit.dart';

void main() {
  group('MvpManage, the owner', () {
    testWidgets('the header says you own it, with the member count', (
      tester,
    ) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      await openManage(tester);

      expect(onManage(find.text('The Usuals')), findsWidgets);
      expect(onManage(find.text(strings.manageYouOwn(7))), findsOneWidget);
      expect(
        onManage(find.text('You own this group · 7 members')),
        findsOneWidget,
      );
    });

    testWidgets('the settings rows: name, photo with Add, Transfer, and '
        'Leave turned off with "Transfer ownership first."', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      await openManage(tester);

      final titles = manageRowTitles(tester);
      expect(titles.take(6), [
        strings.manageGroupName,
        strings.manageGroupPhoto,
        strings.manageTransfer,
        // The album's row (photos-1): the test group has Rounds+.
        strings.photosAlbumTitle,
        strings.manageMuteTitle,
        strings.manageNudgesTitle,
      ]);
      expect(
        find.descendant(
          of: manageRow(strings.manageGroupPhoto),
          matching: find.text(strings.manageAddPhoto),
        ),
        findsOneWidget,
      );
      final transfer = tester.widget<AppListRow>(
        manageRow(strings.manageTransfer),
      );
      expect(transfer.subtitle, strings.manageTransferDetail);
      expect(transfer.onTap, isNotNull);

      final leave = tester.widget<ManageOffRow>(
        onManage(find.byType(ManageOffRow)),
      );
      expect(leave.title, strings.manageLeave);
      expect(leave.detail, strings.manageLeaveOwnerDetail);
      expect(manageRow(strings.manageLeave), findsNothing);
      expect(leaveRow(), findsNothing);
    });

    testWidgets('Members: you first with the Owner tag, then everyone by '
        'name with their birthday and Remove', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      await openManage(tester);

      expect(
        onManage(find.text(strings.crewMembersHeading.toUpperCase())),
        findsOneWidget,
      );
      final titles = manageRowTitles(tester).skip(6).toList();
      expect(titles, [
        strings.crewYou,
        'Alex',
        'Casey',
        'Jordan',
        'Morgan',
        'Riley',
        'Taylor',
      ]);
      expect(
        find.descendant(
          of: manageRow(strings.crewYou),
          matching: find.text(strings.crewOwner),
        ),
        findsOneWidget,
      );
      expect(removeButton(strings.crewYou), findsNothing);
      for (final name in titles.skip(1)) {
        expect(removeButton(name), findsOneWidget, reason: name);
      }
      // Jordan, the second test person, is born on Feb 11; never a year.
      final jordanRow = tester.widget<AppListRow>(manageRow('Jordan'));
      expect(jordanRow.subtitle, 'Birthday Feb 11');
      // Heard as "Remove Jordan".
      expect(
        find.bySemanticsLabel(strings.manageRemoveLabel('Jordan')),
        findsOneWidget,
      );
    });

    testWidgets('once there is a photo, its row says Change', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final crew = FakeCrewRepository.allInOneGroup(
        caller: () => auth.current?.id,
      );
      crew.setPhotoElsewhere('group-1', 'group-1/old.jpg');
      await pumpApp(tester, auth: auth, crew: crew);
      await openManage(tester);

      expect(
        find.descendant(
          of: manageRow(strings.manageGroupPhoto),
          matching: find.text(strings.manageChangePhoto),
        ),
        findsOneWidget,
      );
    });

    testWidgets('alone in the group, Transfer is turned off too', (
      tester,
    ) async {
      final auth = FakeAuth.signedInAs(sam);
      final crew = FakeCrewRepository(caller: () => auth.current?.id)
        ..addGroup(name: 'Just Sam', members: [sam.id]);
      await pumpApp(tester, auth: auth, crew: crew);
      await openManage(tester);

      final off = tester.widgetList<ManageOffRow>(
        onManage(find.byType(ManageOffRow)),
      );
      expect(
        [for (final row in off) row.title],
        [strings.manageTransfer, strings.manageLeave],
      );
      expect(manageRow(strings.manageTransfer), findsNothing);
      expect(onManage(find.text(strings.manageYouOwn(1))), findsOneWidget);
    });
  });

  group('MvpManageMember, a member', () {
    testWidgets('"Sam owns this group", the name to read only, the Owner '
        'row, the note, and Leave group', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
      await openManage(tester);

      expect(
        onManage(find.text('Sam owns this group · 7 members')),
        findsOneWidget,
      );
      expect(manageRowTitles(tester), [
        strings.manageGroupName,
        strings.manageOwnerHeading,
        strings.photosAlbumTitle,
        strings.manageMuteTitle,
        strings.manageNudgesTitle,
      ]);
      expect(
        tester.widget<AppListRow>(manageRow(strings.manageGroupName)).onTap,
        isNull,
      );
      expect(
        find.descendant(
          of: manageRow(strings.manageOwnerHeading),
          matching: find.text('Sam'),
        ),
        findsOneWidget,
      );
      expect(onManage(find.text(strings.manageOnlyOwner)), findsOneWidget);
      expect(tester.widget<ManageLeaveRow>(leaveRow()).onTap, isNotNull);
      expect(
        find.descendant(
          of: leaveRow(),
          matching: find.text(strings.manageLeave),
        ),
        findsOneWidget,
      );
      // Nothing of the owner's: no photo, transfer or Remove.
      expect(manageRow(strings.manageGroupPhoto), findsNothing);
      expect(manageRow(strings.manageTransfer), findsNothing);
      expect(onManage(find.text(strings.manageRemove)), findsNothing);
    });
  });

  group('the screen', () {
    testWidgets('back reads Crew and returns there, the tab bar kept', (
      tester,
    ) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      await openManage(tester);

      expect(find.byType(AppTabBar), findsOneWidget);
      expect(topBarText(strings.tabCrew), findsOneWidget);
      expect(routerPath(tester), AppRoutes.crewManage);
      await tester.tap(topBarText(strings.tabCrew));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.crew);
      expect(find.byType(ManageScreen), findsNothing);
      expect(find.byType(CrewScreen), findsOneWidget);
    });

    testWidgets('screen readers hear it as Group settings', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      await openManage(tester);

      expect(find.bySemanticsLabel(strings.manageTitle), findsOneWidget);
    });

    testWidgets('a first load that fails shows the error state, and Try '
        'again loads it', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final crew = FakeCrewRepository.allInOneGroup(
        caller: () => auth.current?.id,
      )..groupError = const CrewFailure(CrewProblem.unreachable);
      await pumpApp(tester, auth: auth, crew: crew);
      await openManage(tester);

      expect(
        onManage(find.text(strings.manageLoadFailedTitle)),
        findsOneWidget,
      );
      expect(
        onManage(find.text(strings.manageLoadFailedMessage)),
        findsOneWidget,
      );

      crew.groupError = null;
      await tester.tap(
        onManage(
          find.widgetWithText(AppButton, strings.errorStateTryAgain),
        ).first,
      );
      await tester.pumpAndSettle();
      expect(onManage(find.text(strings.manageYouOwn(7))), findsOneWidget);
    });
  });
}
