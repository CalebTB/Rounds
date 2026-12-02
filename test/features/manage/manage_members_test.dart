// Remove a member (MvpManageRemove), Transfer ownership
// (MvpManageTransfer, Motion 19's person tiles) and Leave
// (MvpManageLeave): each asks first, what is sent, where the person ends
// up, and every way it can fail. Sprint 8's "Done when": an owner can't
// leave until ownership is transferred, and is a member afterwards.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/manage/manage_leave_row.dart';
import 'package:rounds/features/manage/manage_off_row.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/manage/transfer_sheet.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/router_path.dart';
import 'manage_test_kit.dart';

/// The person tile for [name] in the Transfer sheet.
Finder tile(String name) => find.descendant(
  of: find.byType(TransferPicker),
  matching: find.widgetWithText(AppPersonTile, name),
);

void main() {
  late FakeAuth auth;
  late FakeCrewRepository crew;

  Future<void> openAs(WidgetTester tester, TestPerson person) async {
    auth = FakeAuth.signedInAs(person);
    crew = FakeCrewRepository.allInOneGroup(caller: () => auth.current?.id);
    await pumpApp(tester, auth: auth, crew: crew);
    await openManage(tester);
  }

  group('Remove a member', () {
    testWidgets('asks first, naming them, with Remove Jordan in danger over '
        'Cancel', (tester) async {
      await openAs(tester, sam);
      await tapAndSettle(tester, removeButton('Jordan'));

      expect(find.text(strings.manageRemoveTitle('Jordan')), findsOneWidget);
      expect(
        find.text(strings.manageRemoveMessage('Jordan', 'The Usuals')),
        findsOneWidget,
      );
      final remove = tester.widget<AppButton>(
        sheetButton(strings.manageRemoveLabel('Jordan')),
      );
      expect(remove.tone, AppButtonTone.danger);
      final cancel = tester.widget<AppButton>(
        sheetButton(strings.topBarCancel),
      );
      expect(cancel.tone, AppButtonTone.ghost);

      await tapAndSettle(tester, sheetButton(strings.topBarCancel));
      expect(crew.removed, isEmpty);
      expect(manageRow('Jordan'), findsOneWidget);
    });

    testWidgets('Remove Jordan takes them out: their row goes and the count '
        'drops', (tester) async {
      await openAs(tester, sam);
      await tapAndSettle(tester, removeButton('Jordan'));
      await tapAndSettle(
        tester,
        sheetButton(strings.manageRemoveLabel('Jordan')),
      );

      expect(crew.removed, [jordan.id]);
      expect(crew.groupOf(jordan.id), isNull);
      expect(manageRow('Jordan'), findsNothing);
      expect(onManage(find.text(strings.manageYouOwn(6))), findsOneWidget);
    });

    testWidgets('not sent: a toast names them, and Retry sends it again', (
      tester,
    ) async {
      await openAs(tester, sam);
      crew.removeFailure = const CrewFailure(CrewProblem.unreachable);
      await tapAndSettle(tester, removeButton('Jordan'));
      await tapAndSettle(
        tester,
        sheetButton(strings.manageRemoveLabel('Jordan')),
      );

      expect(find.text(strings.manageRemoveFailed('Jordan')), findsOneWidget);
      expect(manageRow('Jordan'), findsOneWidget);

      crew.removeFailure = null;
      await tapAndSettle(tester, find.text(strings.toastRetry));
      expect(crew.removed, [jordan.id, jordan.id]);
      expect(manageRow('Jordan'), findsNothing);
    });

    testWidgets('already gone: a toast says so and the list is read again', (
      tester,
    ) async {
      await openAs(tester, sam);
      crew.removeElsewhere('group-1', jordan.id);
      await tapAndSettle(tester, removeButton('Jordan'));
      await tapAndSettle(
        tester,
        sheetButton(strings.manageRemoveLabel('Jordan')),
      );

      expect(find.text(strings.manageMemberGone('Jordan')), findsOneWidget);
      expect(manageRow('Jordan'), findsNothing);
    });

    testWidgets('no longer the owner: a toast says so and the page becomes '
        'a member\'s', (tester) async {
      await openAs(tester, sam);
      crew.transferElsewhere('group-1', alex.id);
      await tapAndSettle(tester, removeButton('Jordan'));
      await tapAndSettle(
        tester,
        sheetButton(strings.manageRemoveLabel('Jordan')),
      );

      expect(find.text(strings.manageNotOwner), findsOneWidget);
      expect(crew.groupOf(jordan.id), 'group-1');
      expect(
        onManage(find.text('Alex owns this group · 7 members')),
        findsOneWidget,
      );
    });
  });

  group('Transfer ownership', () {
    Future<void> openTransfer(WidgetTester tester) async {
      await openAs(tester, sam);
      await tapAndSettle(tester, manageRow(strings.manageTransfer));
    }

    testWidgets('a sheet of person tiles, everyone but you, and the button '
        'turned off until a pick', (tester) async {
      await openTransfer(tester);

      expect(find.text(strings.manageTransfer), findsWidgets);
      expect(
        find.text(strings.manageTransferMessage('The Usuals')),
        findsOneWidget,
      );
      final tiles = tester.widgetList<AppPersonTile>(
        find.descendant(
          of: find.byType(TransferPicker),
          matching: find.byType(AppPersonTile),
        ),
      );
      expect(
        [for (final t in tiles) t.name],
        ['Alex', 'Casey', 'Jordan', 'Morgan', 'Riley', 'Taylor'],
      );
      expect(tiles.every((t) => t.exclusive && !t.picked), isTrue);
      final button = tester.widget<AppButton>(
        sheetButton(strings.manageTransferPickFirst),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('the button names the pick, and a second pick replaces the '
        'first', (tester) async {
      await openTransfer(tester);
      await tapAndSettle(tester, tile('Alex'));
      expect(find.text(strings.manageTransferTo('Alex')), findsWidgets);
      await tapAndSettle(tester, tile('Jordan'));

      expect(find.text(strings.manageTransferTo('Alex')), findsNothing);
      expect(
        tester
            .widget<AppButton>(sheetButton(strings.manageTransferTo('Jordan')))
            .onPressed,
        isNotNull,
      );
      expect(tester.widget<AppPersonTile>(tile('Jordan')).picked, isTrue);
      expect(tester.widget<AppPersonTile>(tile('Alex')).picked, isFalse);
    });

    testWidgets('Make Jordan the owner: a toast says so, and the page '
        'becomes a member\'s, with Leave group', (tester) async {
      await openTransfer(tester);
      await tapAndSettle(tester, tile('Jordan'));
      await tester.tap(sheetButton(strings.manageTransferTo('Jordan')));
      // The confirm toast stays 3 seconds: look while it does.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(crew.transferredTo, [jordan.id]);
      expect(crew.ownerOf('group-1'), jordan.id);
      expect(find.byType(TransferPicker), findsNothing);
      expect(
        find.text(strings.manageTransferred('Jordan', 'The Usuals')),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(
        onManage(find.text('Jordan owns this group · 7 members')),
        findsOneWidget,
      );
      expect(tester.widget<ManageLeaveRow>(leaveRow()).onTap, isNotNull);
    });

    testWidgets('not sent: a toast says so, and Retry sends it again', (
      tester,
    ) async {
      await openTransfer(tester);
      crew.transferFailure = const CrewFailure(CrewProblem.unreachable);
      await tapAndSettle(tester, tile('Jordan'));
      await tapAndSettle(
        tester,
        sheetButton(strings.manageTransferTo('Jordan')),
      );

      expect(find.text(strings.manageTransferFailed), findsOneWidget);
      expect(crew.ownerOf('group-1'), sam.id);
      expect(manageRow(strings.manageTransfer), findsOneWidget);

      crew.transferFailure = null;
      await tapAndSettle(tester, find.text(strings.toastRetry));
      expect(crew.ownerOf('group-1'), jordan.id);
      expect(manageRow(strings.manageOwnerHeading), findsOneWidget);
    });

    testWidgets('picked someone who has left: a toast names them', (
      tester,
    ) async {
      await openTransfer(tester);
      crew.removeElsewhere('group-1', jordan.id);
      await tapAndSettle(tester, tile('Jordan'));
      await tapAndSettle(
        tester,
        sheetButton(strings.manageTransferTo('Jordan')),
      );

      expect(find.text(strings.manageMemberGone('Jordan')), findsOneWidget);
      expect(crew.ownerOf('group-1'), sam.id);
      expect(manageRow('Jordan'), findsNothing);
    });
  });

  group('Leave', () {
    testWidgets('the owner can\'t: the row is turned off and does nothing', (
      tester,
    ) async {
      await openAs(tester, sam);
      final off = onManage(
        find.widgetWithText(ManageOffRow, strings.manageLeave),
      );
      await tapAndSettle(tester, off);

      expect(find.text(strings.manageLeaveTitle('The Usuals')), findsNothing);
      expect(crew.left, isEmpty);
    });

    testWidgets('a member is asked first, with Leave group in danger over '
        'Cancel', (tester) async {
      await openAs(tester, jordan);
      await tapAndSettle(tester, leaveRow());

      expect(find.text(strings.manageLeaveTitle('The Usuals')), findsOneWidget);
      expect(find.text(strings.manageLeaveMessage), findsOneWidget);
      expect(
        tester.widget<AppButton>(sheetButton(strings.manageLeave)).tone,
        AppButtonTone.danger,
      );

      await tapAndSettle(tester, sheetButton(strings.topBarCancel));
      expect(crew.left, isEmpty);
      expect(find.byType(ManageScreen), findsOneWidget);
    });

    testWidgets('Leave group takes them out and on to Join or start a group', (
      tester,
    ) async {
      await openAs(tester, jordan);
      await tapAndSettle(tester, leaveRow());
      await tapAndSettle(tester, sheetButton(strings.manageLeave));

      expect(crew.left, ['group-1']);
      expect(crew.groupOf(jordan.id), isNull);
      expect(routerPath(tester), AppRoutes.join);
      expect(find.byType(AppTabBar), findsNothing);
    });

    testWidgets('not sent: a toast says so, they stay, and Retry leaves', (
      tester,
    ) async {
      await openAs(tester, jordan);
      crew.leaveFailure = const CrewFailure(CrewProblem.unreachable);
      await tapAndSettle(tester, leaveRow());
      await tapAndSettle(tester, sheetButton(strings.manageLeave));

      expect(
        find.text(strings.manageLeaveFailed('The Usuals')),
        findsOneWidget,
      );
      expect(routerPath(tester), AppRoutes.crewManage);

      crew.leaveFailure = null;
      await tapAndSettle(tester, find.text(strings.toastRetry));
      expect(routerPath(tester), AppRoutes.join);
    });

    testWidgets('made owner on another phone meanwhile: a toast says to '
        'transfer first, and the page becomes the owner\'s', (tester) async {
      await openAs(tester, jordan);
      crew.transferElsewhere('group-1', jordan.id);
      await tapAndSettle(tester, leaveRow());
      await tapAndSettle(tester, sheetButton(strings.manageLeave));

      expect(find.text(strings.manageLeaveOwnerDetail), findsWidgets);
      expect(crew.groupOf(jordan.id), 'group-1');
      expect(manageRow(strings.manageTransfer), findsOneWidget);
    });

    testWidgets('removed on another phone meanwhile, heard live: on to Join '
        'or start a group without a tap', (tester) async {
      await openAs(tester, jordan);
      crew.removeElsewhere('group-1', jordan.id);
      await tester.pumpAndSettle();

      expect(routerPath(tester), AppRoutes.join);
    });

    testWidgets('removed on another phone while this one was offline: Leave '
        'finds out, and on to Join or start a group', (tester) async {
      await openAs(tester, jordan);
      crew.removeElsewhere('group-1', jordan.id, heard: false);
      await tapAndSettle(tester, leaveRow());
      await tapAndSettle(tester, sheetButton(strings.manageLeave));

      expect(routerPath(tester), AppRoutes.join);
    });

    testWidgets('an owner transfers, is a member afterwards, and can leave', (
      tester,
    ) async {
      await openAs(tester, sam);
      await tapAndSettle(tester, manageRow(strings.manageTransfer));
      await tapAndSettle(tester, tile('Jordan'));
      await tapAndSettle(
        tester,
        sheetButton(strings.manageTransferTo('Jordan')),
      );
      await tapAndSettle(tester, leaveRow());
      await tapAndSettle(tester, sheetButton(strings.manageLeave));

      expect(crew.left, ['group-1']);
      expect(crew.groupOf(sam.id), isNull);
      expect(crew.groupOf(jordan.id), 'group-1');
      expect(routerPath(tester), AppRoutes.join);
    });
  });
}
