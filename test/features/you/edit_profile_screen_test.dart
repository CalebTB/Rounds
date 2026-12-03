// Edit profile (MvpYouEdit): it opens with your profile as saved, the year
// and the birthday reminders switch included; Save waits for a change,
// sends only what changed, and goes back to Your profile, which shows it;
// a new photo is uploaded, its path saved and the old photo deleted; a
// failed save says so with Retry.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/photos/photo_picker.dart';
import 'package:rounds/core/photos/profile_photo_store.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/money/pay_links.dart';
import 'package:rounds/features/you/edit_profile_screen.dart';
import 'package:rounds/features/you/you_profile.dart';
import 'package:rounds/features/you/you_repository.dart';
import 'package:rounds/features/you/you_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_you_repository.dart';
import 'you_test_kit.dart';

/// The field labelled [label] on Edit profile.
Finder field(String label) =>
    onEdit(find.widgetWithText(AppTextField, label)).first;

Future<void> typeIn(WidgetTester tester, String label, String text) async {
  await tester.enterText(
    find.descendant(of: field(label), matching: find.byType(EditableText)),
    text,
  );
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester) async {
  await tester.tap(saveButton);
  await tester.pumpAndSettle();
}

/// Jordan with a saved year and a saved photo.
FakeYouRepository jordanWithYearAndPhoto() =>
    FakeYouRepository(caller: () => jordan.id)
      ..years[jordan.id] = 1994
      ..put(
        jordan.id,
        const YouProfile(
          firstName: 'Jordan',
          birthMonth: 2,
          birthDay: 11,
          photoPath: 'jordan/old.jpg',
        ),
      );

void main() {
  testWidgets('it opens with your values, the year from my_birth_year, and '
      'Save waits for a change', (tester) async {
    final world = await pumpYou(tester, you: jordanWithYearAndPhoto());
    world.money.putPayLinks(jordan.id, const PayLinks(venmo: 'jordan'));
    await openEdit(tester);

    expect(onEdit(find.text(strings.editProfileTitle)), findsOneWidget);
    expect(find.byType(AppTabBar), findsNothing);
    expect(onEdit(find.text('Jordan')), findsOneWidget);
    expect(onEdit(find.text('11')), findsOneWidget);
    expect(onEdit(find.text('1994')), findsOneWidget);
    expect(onEdit(find.text('@jordan')), findsOneWidget);
    expect(
      tester.widget<AppSwitch>(onEdit(find.byType(AppSwitch))).value,
      isTrue,
    );
    expect(saveEnabled(tester), isFalse);

    await typeIn(tester, strings.profileFirstNameLabel, 'Jordy');
    expect(saveEnabled(tester), isTrue);
    await typeIn(tester, strings.profileFirstNameLabel, 'Jordan');
    expect(saveEnabled(tester), isFalse, reason: 'back as it was');
  });

  testWidgets('Save sends the name, birthday and switch, then Your profile '
      'shows them; the pay links go through set_pay_links', (tester) async {
    final world = await pumpYou(tester);
    await openEdit(tester);

    await typeIn(tester, strings.profileFirstNameLabel, 'Jordy');
    await tester.tap(onEdit(find.byType(AppSwitch)));
    await tester.pumpAndSettle();
    final zelle = onEdit(
      find.widgetWithText(AppTextField, strings.payLinksZelle),
    );
    await tester.ensureVisible(zelle);
    await tester.enterText(
      find.descendant(of: zelle, matching: find.byType(EditableText)),
      'jordan@example.com',
    );
    await tester.pumpAndSettle();
    await save(tester);

    expect(find.byType(EditProfileScreen), findsNothing);
    expect(find.byType(YouScreen), findsOneWidget);
    final sent = world.you.saved.single;
    expect(sent.personId, jordan.id);
    expect(
      sent.changes,
      YouChanges(
        firstName: 'Jordy',
        birthMonth: 2,
        birthDay: 11,
        birthYear: null,
        birthdayReminders: false,
      ),
    );
    expect(world.money.savedPayLinks.single.zelle, 'jordan@example.com');
    expect(world.you.photoPaths, isEmpty, reason: 'the photo is unchanged');
    expect(onYou(find.text('Jordy')), findsOneWidget);
    expect(onYou(find.text('jordan@example.com')), findsOneWidget);
  });

  testWidgets('taking the year off saves no year', (tester) async {
    final world = await pumpYou(tester, you: jordanWithYearAndPhoto());
    await openEdit(tester);

    await typeIn(tester, strings.profileYearLabel, '');
    expect(saveEnabled(tester), isTrue);
    await save(tester);

    expect(world.you.saved.single.changes.birthYear, isNull);
    expect(world.you.years[jordan.id], isNull);
    expect(world.money.savedPayLinks, isEmpty, reason: 'links unchanged');
  });

  testWidgets('a new photo is uploaded, its path saved, and the old one '
      'deleted after', (tester) async {
    final world = await pumpYou(tester, you: jordanWithYearAndPhoto());
    await openEdit(tester);

    await tester.tap(
      onEdit(find.bySemanticsLabel(strings.editProfilePhotoLabel)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.managePhotoChoose));
    await tester.pumpAndSettle();
    expect(world.picker.asked, [PhotoSource.library]);
    expect(world.picker.maxSideAsked, profilePhotoMaxSide);
    expect(saveEnabled(tester), isTrue);
    await save(tester);

    expect(world.photos.uploads.single.personId, jordan.id);
    expect(world.photos.uploads.single.jpeg, pickedPhoto);
    expect(world.you.photoPaths, ['${jordan.id}/photo-1.jpg']);
    expect(world.photos.deletes, ['jordan/old.jpg']);
    expect(world.you.saved, isEmpty, reason: 'only the photo changed');
    expect(find.byType(YouScreen), findsOneWidget);
  });

  testWidgets('Remove photo saves no photo and deletes the old one', (
    tester,
  ) async {
    final world = await pumpYou(tester, you: jordanWithYearAndPhoto());
    await openEdit(tester);

    await tester.tap(
      onEdit(find.bySemanticsLabel(strings.editProfilePhotoLabel)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.managePhotoRemove));
    await tester.pumpAndSettle();
    await save(tester);

    expect(world.photos.uploads, isEmpty);
    expect(world.you.photoPaths, [null]);
    expect(world.photos.deletes, ['jordan/old.jpg']);
  });

  testWidgets('a failed save shows the problem toast, keeps what was typed, '
      'and Retry saves', (tester) async {
    final world = await pumpYou(tester);
    await openEdit(tester);
    world.you.saveFailure = const YouFailure(YouProblem.unreachable);

    await typeIn(tester, strings.profileFirstNameLabel, 'Jordy');
    await save(tester);

    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(find.text(strings.editProfileSaveFailed), findsOneWidget);
    expect(onEdit(find.text('Jordy')), findsOneWidget);

    world.you.saveFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(find.byType(EditProfileScreen), findsNothing);
    expect(world.you.saved.single.changes.firstName, 'Jordy');
  });

  testWidgets('a name the server refuses is marked, and Save waits for a '
      'new one', (tester) async {
    final world = await pumpYou(tester);
    await openEdit(tester);
    world.you.saveFailure = const YouFailure(YouProblem.refused);

    await typeIn(tester, strings.profileFirstNameLabel, 'Jordy');
    await save(tester);

    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(find.text(strings.editProfileSaveFailed), findsNothing);
    expect(saveEnabled(tester), isFalse);
    await typeIn(tester, strings.profileFirstNameLabel, 'Jo');
    expect(saveEnabled(tester), isTrue);
  });

  testWidgets('a failed photo upload saves nothing and says so', (
    tester,
  ) async {
    final world = await pumpYou(tester);
    world.photos.failure = const ProfilePhotoFailure(
      ProfilePhotoProblem.unreachable,
    );
    await openEdit(tester);
    await tester.tap(
      onEdit(find.bySemanticsLabel(strings.editProfilePhotoLabel)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.managePhotoTake));
    await tester.pumpAndSettle();
    await save(tester);

    expect(find.text(strings.editProfileSaveFailed), findsOneWidget);
    expect(world.you.photoPaths, isEmpty);
  });

  testWidgets('Cancel closes without saving', (tester) async {
    final world = await pumpYou(tester);
    await openEdit(tester);
    await typeIn(tester, strings.profileFirstNameLabel, 'Jordy');

    await tester.tap(onEdit(find.text(strings.topBarCancel)));
    await tester.pumpAndSettle();

    expect(find.byType(EditProfileScreen), findsNothing);
    expect(find.byType(YouScreen), findsOneWidget);
    expect(world.you.saved, isEmpty);
    expect(onYou(find.text('Jordan')), findsOneWidget);
  });
}
