// The owner's rename sheet (no board) and the group photo through the
// phone's own action sheet, camera and photo library (MvpManagePhoto):
// what is sent, what is shown after, and every way it can fail.
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActionSheet;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/photos/photo_picker.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/crew/group_photo_store.dart';
import 'package:rounds/features/manage/rename_sheet.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_photos.dart';
import 'manage_test_kit.dart';

/// The rename sheet's field.
Finder renameField() => find.descendant(
  of: find.byType(RenameSheet),
  matching: find.byType(EditableText),
);

/// The photo row's value: Add or Change.
Finder photoValue(String value) => find.descendant(
  of: manageRow(strings.manageGroupPhoto),
  matching: find.text(value),
);

void main() {
  late FakeAuth auth;
  late FakeCrewRepository crew;
  late FakePhotoPicker picker;
  late FakeGroupPhotoStore photos;

  setUp(() {
    auth = FakeAuth.signedInAs(sam);
    crew = FakeCrewRepository.allInOneGroup(caller: () => auth.current?.id);
    picker = FakePhotoPicker(photo: testPhotoBytes);
    photos = FakeGroupPhotoStore();
  });

  Future<void> open(WidgetTester tester) async {
    await pumpApp(
      tester,
      auth: auth,
      crew: crew,
      photoPicker: picker,
      groupPhotos: photos,
    );
    await openManage(tester);
  }

  group('Rename group', () {
    Future<void> openRename(WidgetTester tester) async {
      await open(tester);
      await tapAndSettle(tester, manageRow(strings.manageGroupName));
    }

    testWidgets('Group name opens the sheet: the name in its field, Save '
        'turned off until it changes', (tester) async {
      await openRename(tester);

      expect(find.text(strings.manageRenameTitle), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(RenameSheet),
          matching: find.text(strings.manageGroupName),
        ),
        findsWidgets,
      );
      expect(
        tester.widget<EditableText>(renameField()).controller.text,
        'The Usuals',
      );
      expect(
        tester
            .widget<AppButton>(sheetButton(strings.manageRenameSave))
            .onPressed,
        isNull,
      );

      await tester.enterText(renameField(), '   ');
      await tester.pump();
      expect(
        tester
            .widget<AppButton>(sheetButton(strings.manageRenameSave))
            .onPressed,
        isNull,
      );
    });

    testWidgets('Save renames the group, closes the sheet and shows the new '
        'name', (tester) async {
      await openRename(tester);
      await tester.enterText(renameField(), 'Friday Crew');
      await tester.pump();
      await tapAndSettle(tester, sheetButton(strings.manageRenameSave));

      expect(crew.renamedTo, ['Friday Crew']);
      expect(crew.nameOf('group-1'), 'Friday Crew');
      expect(find.byType(RenameSheet), findsNothing);
      expect(
        find.descendant(
          of: manageRow(strings.manageGroupName),
          matching: find.text('Friday Crew'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a refused name says why under the field, in Start a '
        'group\'s words, and the sheet stays', (tester) async {
      crew.renameFailure = const CrewFailure(CrewProblem.nameRefused);
      await openRename(tester);
      await tester.enterText(renameField(), 'Bad name');
      await tester.pump();
      await tapAndSettle(tester, sheetButton(strings.manageRenameSave));

      expect(find.byType(RenameSheet), findsOneWidget);
      expect(find.text(strings.joinGroupNameRefused), findsOneWidget);
      expect(crew.nameOf('group-1'), 'The Usuals');

      // Typing again clears it.
      await tester.enterText(renameField(), 'Better name');
      await tester.pumpAndSettle();
      expect(find.text(strings.joinGroupNameRefused), findsNothing);
    });

    testWidgets('the field stops at the group name limit', (tester) async {
      await openRename(tester);
      final field = tester.widget<EditableText>(renameField());
      await tester.enterText(renameField(), 'x' * 60);
      await tester.pump();
      expect(field.controller.text.length, lessThanOrEqualTo(40));
    });

    testWidgets('not sent: the sheet closes, a toast says so, and Retry '
        'sends the same name', (tester) async {
      crew.renameFailure = const CrewFailure(CrewProblem.unreachable);
      await openRename(tester);
      await tester.enterText(renameField(), 'Friday Crew');
      await tester.pump();
      await tapAndSettle(tester, sheetButton(strings.manageRenameSave));

      expect(find.byType(RenameSheet), findsNothing);
      expect(find.text(strings.manageRenameFailed), findsOneWidget);
      expect(crew.nameOf('group-1'), 'The Usuals');

      crew.renameFailure = null;
      await tapAndSettle(tester, find.text(strings.toastRetry));
      expect(crew.renamedTo, ['Friday Crew', 'Friday Crew']);
      expect(crew.nameOf('group-1'), 'Friday Crew');
      expect(find.text(strings.manageRenameFailed), findsNothing);
    });

    testWidgets('no longer the owner: a toast says so and the page becomes '
        'a member\'s', (tester) async {
      await openRename(tester);
      crew.transferElsewhere('group-1', jordan.id);
      await tester.enterText(renameField(), 'Friday Crew');
      await tester.pump();
      await tapAndSettle(tester, sheetButton(strings.manageRenameSave));

      expect(find.text(strings.manageNotOwner), findsOneWidget);
      expect(
        onManage(find.text('Jordan owns this group · 7 members')),
        findsOneWidget,
      );
      expect(crew.nameOf('group-1'), 'The Usuals');
    });
  });

  group('Group photo', () {
    testWidgets('the phone\'s own action sheet: Take photo and Choose photo, '
        'with no Remove before there is one', (tester) async {
      await open(tester);
      await tapAndSettle(tester, manageRow(strings.manageGroupPhoto));

      expect(find.byType(CupertinoActionSheet), findsOneWidget);
      expect(find.text(strings.managePhotoTake), findsOneWidget);
      expect(find.text(strings.managePhotoChoose), findsOneWidget);
      expect(find.text(strings.managePhotoRemove), findsNothing);
      expect(find.text(strings.topBarCancel), findsOneWidget);

      await tapAndSettle(tester, find.text(strings.topBarCancel));
      expect(picker.asked, isEmpty);
    });

    testWidgets('Choose photo uploads it, points the group at it, and the '
        'row says Change', (tester) async {
      await open(tester);
      await tapAndSettle(tester, manageRow(strings.manageGroupPhoto));
      await tapAndSettle(tester, find.text(strings.managePhotoChoose));

      expect(picker.asked, [PhotoSource.library]);
      expect(picker.maxSideAsked, groupPhotoMaxSide);
      expect(photos.stored.keys, ['group-1/photo-1.jpg']);
      expect(crew.photosSet, ['group-1/photo-1.jpg']);
      expect(crew.photoOf('group-1'), 'group-1/photo-1.jpg');
      expect(photos.deleted, isEmpty);
      expect(photoValue(strings.manageChangePhoto), findsOneWidget);
    });

    testWidgets('Take photo opens the camera; the mark opens the same '
        'sheet', (tester) async {
      await open(tester);
      final mark = onManage(find.bySemanticsLabel(strings.manageAddPhotoLabel));
      await tapAndSettle(tester, mark.first);
      await tapAndSettle(tester, find.text(strings.managePhotoTake));

      expect(picker.asked, [PhotoSource.camera]);
      expect(crew.photosSet, ['group-1/photo-1.jpg']);
    });

    testWidgets('a new photo replaces the old, which is deleted once the '
        'group no longer points at it', (tester) async {
      crew.setPhotoElsewhere('group-1', 'group-1/old.jpg');
      await open(tester);
      await tapAndSettle(tester, manageRow(strings.manageGroupPhoto));
      await tapAndSettle(tester, find.text(strings.managePhotoChoose));

      expect(crew.photosSet, ['group-1/photo-1.jpg']);
      expect(photos.deleted, ['group-1/old.jpg']);
    });

    testWidgets('Remove photo goes back to the letter tile and deletes the '
        'old one', (tester) async {
      crew.setPhotoElsewhere('group-1', 'group-1/old.jpg');
      await open(tester);
      await tapAndSettle(tester, manageRow(strings.manageGroupPhoto));
      expect(find.text(strings.managePhotoRemove), findsOneWidget);
      await tapAndSettle(tester, find.text(strings.managePhotoRemove));

      expect(picker.asked, isEmpty);
      expect(crew.photosSet, [null]);
      expect(photos.deleted, ['group-1/old.jpg']);
      expect(photoValue(strings.manageAddPhoto), findsOneWidget);
      expect(onManage(find.byType(GroupLetterTile)), findsOneWidget);
    });

    testWidgets('backing out of the picker does nothing', (tester) async {
      picker.photo = null;
      await open(tester);
      await tapAndSettle(tester, manageRow(strings.manageGroupPhoto));
      await tapAndSettle(tester, find.text(strings.managePhotoChoose));

      expect(picker.asked, [PhotoSource.library]);
      expect(photos.stored, isEmpty);
      expect(crew.photosSet, isEmpty);
      expect(find.text(strings.managePhotoFailed), findsNothing);
    });

    testWidgets('an upload that fails says so, and Retry sends the same '
        'photo', (tester) async {
      photos.uploadFailure = const CrewFailure(CrewProblem.unreachable);
      await open(tester);
      await tapAndSettle(tester, manageRow(strings.manageGroupPhoto));
      await tapAndSettle(tester, find.text(strings.managePhotoChoose));

      expect(find.text(strings.managePhotoFailed), findsOneWidget);
      expect(crew.photosSet, isEmpty);
      expect(photoValue(strings.manageAddPhoto), findsOneWidget);

      photos.uploadFailure = null;
      await tapAndSettle(tester, find.text(strings.toastRetry));
      // Picked once; the Retry sends what was picked.
      expect(picker.asked, [PhotoSource.library]);
      expect(photos.stored.values.single, testPhotoBytes);
      expect(crew.photosSet, ['group-1/photo-1.jpg']);
      expect(photoValue(strings.manageChangePhoto), findsOneWidget);
    });

    testWidgets('when the group can\'t be pointed at it, the new photo is '
        'deleted and the old one kept', (tester) async {
      crew.setPhotoElsewhere('group-1', 'group-1/old.jpg');
      crew.photoFailure = const CrewFailure(CrewProblem.unreachable);
      await open(tester);
      await tapAndSettle(tester, manageRow(strings.manageGroupPhoto));
      await tapAndSettle(tester, find.text(strings.managePhotoChoose));

      expect(find.text(strings.managePhotoFailed), findsOneWidget);
      expect(photos.deleted, ['group-1/photo-1.jpg']);
      expect(photos.stored, isEmpty);
      expect(crew.photoOf('group-1'), 'group-1/old.jpg');
    });

    testWidgets('removing the photo when it can\'t be saved says so and '
        'keeps it', (tester) async {
      crew.setPhotoElsewhere('group-1', 'group-1/old.jpg');
      crew.photoFailure = const CrewFailure(CrewProblem.unreachable);
      await open(tester);
      await tapAndSettle(tester, manageRow(strings.manageGroupPhoto));
      await tapAndSettle(tester, find.text(strings.managePhotoRemove));

      expect(find.text(strings.managePhotoFailed), findsOneWidget);
      expect(photos.deleted, isEmpty);
      expect(photoValue(strings.manageChangePhoto), findsOneWidget);
    });

    testWidgets('no longer the owner: a toast says so and the page becomes '
        'a member\'s', (tester) async {
      await open(tester);
      crew.transferElsewhere('group-1', jordan.id);
      await tapAndSettle(tester, manageRow(strings.manageGroupPhoto));
      await tapAndSettle(tester, find.text(strings.managePhotoChoose));

      expect(find.text(strings.manageNotOwner), findsOneWidget);
      expect(manageRow(strings.manageGroupPhoto), findsNothing);
      expect(manageRow(strings.manageOwnerHeading), findsOneWidget);
    });
  });
}
