// Group settings and its sheets hold on the smallest, an everyday and the
// largest phone, at 1x, 2x and 3.1x text: every word readable and none
// broken, every button whole, nothing cut short. The owner's view carries
// a group name as long as the limit allows, for long content.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/manage/manage_camera_badge.dart';
import 'package:rounds/features/manage/manage_off_row.dart';
import 'package:rounds/features/manage/transfer_sheet.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'manage_test_kit.dart';

/// Forty characters, the group name limit, in words.
const longName = 'The Saturday Morning Pancake Supper Club';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      Future<FakeCrewRepository> open(
        WidgetTester tester, {
        required FakeAuth auth,
        String name = 'The Usuals',
        Object? groupError,
      }) async {
        final crew = FakeCrewRepository(caller: () => auth.current?.id)
          ..addGroup(
            name: name,
            members: [for (final person in fakePeople.keys) person],
          )
          ..groupError = groupError;
        await pumpApp(
          tester,
          auth: auth,
          crew: crew,
          phone: phone,
          textScale: scale,
        );
        await openManage(tester);
        expect(tester.takeException(), isNull);
        return crew;
      }

      testWidgets('MvpManage, a long name: nothing is clipped $where', (
        tester,
      ) async {
        await open(tester, auth: FakeAuth.signedInAs(sam), name: longName);

        await expectReachable(tester, topBarText(strings.tabCrew));
        await expectReachable(tester, onManage(find.text(longName)).first);
        await expectReachable(
          tester,
          onManage(find.text(strings.manageYouOwn(7))),
        );
        // The camera badge hangs past the mark's corner, never off screen
        // or under the words.
        await expectReachable(
          tester,
          onManage(find.byType(ManageCameraBadge)),
          tappable: false,
        );
        expect(
          tester
              .getRect(onManage(find.byType(ManageCameraBadge)))
              .overlaps(tester.getRect(onManage(find.text(longName)).first)),
          isFalse,
        );
        // The settings rows are words, read by scrolling where a row is
        // taller than the room between the bars, as the long name's and
        // Transfer's two lines are at the largest text on the smallest
        // phone.
        for (final row in [
          manageRow(strings.manageGroupName),
          manageRow(strings.manageGroupPhoto),
          manageRow(strings.manageTransfer),
          onManage(find.widgetWithText(ManageOffRow, strings.manageLeave)),
        ]) {
          await expectReachable(tester, row, tappable: false);
        }
        for (final name in [
          strings.crewYou,
          'Alex',
          'Casey',
          'Jordan',
          'Morgan',
          'Riley',
          'Taylor',
        ]) {
          await expectReachable(
            tester,
            manageRow(name),
            whole: true,
            tappable: false,
          );
        }
        await expectReachable(tester, removeButton('Taylor'), whole: true);
        expectNoBrokenWords(
          tester,
          // "ownership" at the largest text on the smallest phone is wider
          // than all the room a row with a chevron gives its title.
          widerThanBox: widerThanTheirBox(tester, {
            find.descendant(
              of: manageRow(strings.manageTransfer),
              matching: find.text(strings.manageTransfer),
            ): chevronRowRoom(
              phone,
            ),
          }),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpManageMember: nothing is clipped $where', (tester) async {
        await open(tester, auth: FakeAuth.signedInAs(jordan));

        await expectReachable(
          tester,
          onManage(find.text('Sam owns this group · 7 members')),
        );
        await expectReachable(
          tester,
          manageRow(strings.manageOwnerHeading),
          whole: true,
          tappable: false,
        );
        await expectReachable(
          tester,
          onManage(find.text(strings.manageOnlyOwner)),
        );
        await expectReachable(tester, leaveRow(), whole: true);
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpManageRemove: nothing is clipped $where', (tester) async {
        await open(tester, auth: FakeAuth.signedInAs(sam));
        await tapAndSettle(tester, removeButton('Jordan'));

        await expectReachable(
          tester,
          find.text(strings.manageRemoveTitle('Jordan')),
        );
        await expectReachable(
          tester,
          find.text(strings.manageRemoveMessage('Jordan', 'The Usuals')),
        );
        await expectReachable(
          tester,
          sheetButton(strings.manageRemoveLabel('Jordan')),
          whole: true,
        );
        await expectReachable(
          tester,
          sheetButton(strings.topBarCancel),
          whole: true,
        );
        expectNoBrokenWords(
          tester,
          within: find.byType(AppSheetPanel),
          // A title word wider than all the room beside the sheet's close
          // button, as "ownership" is at the largest text on the smallest
          // phone (as Cancel event's sheet, cancel_sizes_test.dart).
          widerThanBox: sheetTitleWider(
            tester,
            phone,
            strings.manageRemoveTitle('Jordan'),
          ),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpManageLeave: nothing is clipped $where', (tester) async {
        await open(tester, auth: FakeAuth.signedInAs(jordan));
        await tapAndSettle(tester, leaveRow());

        await expectReachable(
          tester,
          find.text(strings.manageLeaveTitle('The Usuals')),
        );
        await expectReachable(tester, find.text(strings.manageLeaveMessage));
        await expectReachable(
          tester,
          sheetButton(strings.manageLeave),
          whole: true,
        );
        expectNoBrokenWords(
          tester,
          within: find.byType(AppSheetPanel),
          // A title word wider than all the room beside the sheet's close
          // button, as "ownership" is at the largest text on the smallest
          // phone (as Cancel event's sheet, cancel_sizes_test.dart).
          widerThanBox: sheetTitleWider(
            tester,
            phone,
            strings.manageLeaveTitle('The Usuals'),
          ),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpManageTransfer, Jordan picked: nothing is clipped '
          '$where', (tester) async {
        await open(tester, auth: FakeAuth.signedInAs(sam));
        await tapAndSettle(tester, manageRow(strings.manageTransfer));
        await tapAndSettle(
          tester,
          find.descendant(
            of: find.byType(TransferPicker),
            matching: find.widgetWithText(AppPersonTile, 'Jordan'),
          ),
        );

        await expectReachable(
          tester,
          find.text(strings.manageTransferMessage('The Usuals')),
        );
        for (final name in ['Alex', 'Casey', 'Morgan', 'Riley', 'Taylor']) {
          await expectReachable(
            tester,
            find.widgetWithText(AppPersonTile, name),
            whole: true,
          );
        }
        await expectReachable(
          tester,
          sheetButton(strings.manageTransferTo('Jordan')),
          whole: true,
        );
        expectNoBrokenWords(
          tester,
          within: find.byType(AppSheetPanel),
          // A title word wider than all the room beside the sheet's close
          // button, as "ownership" is at the largest text on the smallest
          // phone (as Cancel event's sheet, cancel_sizes_test.dart).
          widerThanBox: sheetTitleWider(tester, phone, strings.manageTransfer),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('Rename group: nothing is clipped $where', (tester) async {
        await open(tester, auth: FakeAuth.signedInAs(sam));
        await tapAndSettle(tester, manageRow(strings.manageGroupName));

        await expectReachable(tester, find.text(strings.manageRenameTitle));
        await expectReachable(
          tester,
          sheetButton(strings.manageRenameSave),
          whole: true,
          tappable: false,
        );
        expectNoBrokenWords(
          tester,
          within: find.byType(AppSheetPanel),
          // A title word wider than all the room beside the sheet's close
          // button, as "ownership" is at the largest text on the smallest
          // phone (as Cancel event's sheet, cancel_sizes_test.dart).
          widerThanBox: sheetTitleWider(
            tester,
            phone,
            strings.manageRenameTitle,
          ),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('Group settings couldn\'t load: nothing is clipped $where', (
        tester,
      ) async {
        await open(
          tester,
          auth: FakeAuth.signedInAs(sam),
          groupError: const CrewFailure(CrewProblem.unreachable),
        );

        await expectReachable(
          tester,
          onManage(find.text(strings.manageLoadFailedTitle)),
        );
        await expectReachable(
          tester,
          onManage(find.text(strings.manageLoadFailedMessage)),
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
