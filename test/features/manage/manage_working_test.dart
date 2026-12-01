// Group settings shows a change's work on its row while it is on its way
// (Caleb, Dec 1; no board draws it): the loader in place of the chevron on
// Group name, Group photo and Transfer ownership, "Removing" on that
// member's Remove, and the loader at the end of a member's Leave group,
// which ignores a tap meanwhile. Each goes once the change lands.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/manage/manage_working.dart';
import 'package:rounds/features/manage/rename_sheet.dart';
import 'package:rounds/features/manage/transfer_sheet.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_photos.dart';
import 'manage_test_kit.dart';

/// The loader on the row titled [title].
Finder workingOn(String title) =>
    find.descendant(of: manageRow(title), matching: find.byType(ManageWorking));

/// Lets a sheet close and the screen redraw, without settling: the loader
/// breathes for as long as the change is held.
Future<void> letSheetClose(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(AppDurations.durationSlow);
  await tester.pump(AppDurations.durationSlow);
}

void main() {
  late FakeAuth auth;
  late FakeCrewRepository crew;
  late FakeGroupPhotoStore photos;
  late Completer<void> hold;

  Future<void> openAs(WidgetTester tester, TestPerson person) async {
    auth = FakeAuth.signedInAs(person);
    crew = FakeCrewRepository.allInOneGroup(caller: () => auth.current?.id);
    photos = FakeGroupPhotoStore();
    await pumpApp(
      tester,
      auth: auth,
      crew: crew,
      photoPicker: FakePhotoPicker(photo: testPhotoBytes),
      groupPhotos: photos,
    );
    await openManage(tester);
    hold = Completer<void>();
  }

  /// Lets the held change land, and everything settle.
  Future<void> land(WidgetTester tester) async {
    hold.complete();
    await tester.pumpAndSettle();
  }

  testWidgets('Remove: that member\'s button reads Removing with the loader '
      'until they are gone; nobody else\'s does', (tester) async {
    await openAs(tester, sam);
    await tapAndSettle(tester, removeButton('Jordan'));
    crew.hold = hold;
    await tester.tap(sheetButton(strings.manageRemoveLabel('Jordan')));
    await letSheetClose(tester);

    final jordans = tester.widget<AppButton>(removeButton('Jordan'));
    expect(jordans.loading, isTrue);
    expect(jordans.loadingLabel, strings.manageRemoving);
    expect(tester.widget<AppButton>(removeButton('Taylor')).loading, isFalse);
    expect(onManage(find.byType(ManageWorking)), findsNothing);

    await land(tester);
    expect(manageRow('Jordan'), findsNothing);
    expect(onManage(find.byType(ManageWorking)), findsNothing);
  });

  testWidgets('Transfer ownership: the loader in place of the chevron until '
      'the page becomes a member\'s', (tester) async {
    await openAs(tester, sam);
    await tapAndSettle(tester, manageRow(strings.manageTransfer));
    await tapAndSettle(
      tester,
      find.descendant(
        of: find.byType(TransferPicker),
        matching: find.widgetWithText(AppPersonTile, 'Jordan'),
      ),
    );
    crew.hold = hold;
    await tester.tap(sheetButton(strings.manageTransferTo('Jordan')));
    await letSheetClose(tester);

    expect(workingOn(strings.manageTransfer), findsOneWidget);
    expect(
      find.descendant(
        of: manageRow(strings.manageTransfer),
        matching: find.byType(AppRowChevron),
      ),
      findsNothing,
    );

    await land(tester);
    expect(onManage(find.byType(ManageWorking)), findsNothing);
    expect(
      onManage(find.text('Jordan owns this group · 7 members')),
      findsOneWidget,
    );
  });

  testWidgets('Group photo: the loader on its row while the photo uploads, '
      'then Change', (tester) async {
    await openAs(tester, sam);
    await tapAndSettle(tester, manageRow(strings.manageGroupPhoto));
    photos.hold = hold;
    await tester.tap(find.text(strings.managePhotoChoose));
    await letSheetClose(tester);

    expect(workingOn(strings.manageGroupPhoto), findsOneWidget);

    await land(tester);
    expect(onManage(find.byType(ManageWorking)), findsNothing);
    expect(crew.photoOf('group-1'), isNotNull);
  });

  testWidgets(
    'Group name: a Retry from the toast shows the loader on its row',
    (tester) async {
      await openAs(tester, sam);
      await tapAndSettle(tester, manageRow(strings.manageGroupName));
      await tester.enterText(
        find.descendant(
          of: find.byType(RenameSheet),
          matching: find.byType(EditableText),
        ),
        'The Regulars',
      );
      await tester.pump();
      crew.renameFailure = const CrewFailure(CrewProblem.unreachable);
      await tapAndSettle(tester, sheetButton(strings.manageRenameSave));
      expect(find.text(strings.manageRenameFailed), findsOneWidget);

      crew.renameFailure = null;
      crew.hold = hold;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pump();
      await tester.pump(AppDurations.durationBase);
      expect(workingOn(strings.manageGroupName), findsOneWidget);

      await land(tester);
      expect(onManage(find.byType(ManageWorking)), findsNothing);
      expect(crew.nameOf('group-1'), 'The Regulars');
    },
  );

  testWidgets('Leave group: the loader at the row\'s end, and a tap '
      'meanwhile does nothing', (tester) async {
    await openAs(tester, jordan);
    await tapAndSettle(tester, leaveRow());
    crew.hold = hold;
    await tester.tap(sheetButton(strings.manageLeave));
    await letSheetClose(tester);

    expect(
      find.descendant(of: leaveRow(), matching: find.byType(ManageWorking)),
      findsOneWidget,
    );
    await tester.tap(leaveRow());
    await tester.pump();
    expect(find.text(strings.manageLeaveTitle('The Usuals')), findsNothing);

    await land(tester);
    expect(find.byType(ManageScreen), findsNothing);
  });
}
