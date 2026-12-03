import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/account_button.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/photos/photo_providers.dart';
import 'package:rounds/core/photos/profile_photo_store.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_text_button.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/you/edit_profile_screen.dart';
import 'package:rounds/features/you/you_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_money_repository.dart';
import '../../support/fake_photos.dart';
import '../../support/fake_time_zone.dart';
import '../../support/fake_you_repository.dart';

/// Sam, the group's owner.
final sam = testPeople[0];

/// Jordan: not the group's owner (Sam is), born Feb 11 (`fakePeople`).
final jordan = testPeople[1];

/// A real 1×1 PNG, so a picked photo can be drawn.
final pickedPhoto = Uint8List.fromList(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
    '60e6kgAAAABJRU5ErkJggg==',
  ),
);

/// Profile photos in memory: [upload] answers `<person>/photo-<n>.jpg`.
/// With [failure] set, [upload] throws it.
class FakeProfilePhotoStore implements ProfilePhotoStore {
  final uploads = <({String personId, Uint8List jpeg})>[];
  final deletes = <String>[];
  ProfilePhotoFailure? failure;

  @override
  Future<String> upload(String personId, Uint8List jpeg) async {
    final error = failure;
    if (error != null) throw error;
    uploads.add((personId: personId, jpeg: jpeg));
    return '$personId/photo-${uploads.length}.jpg';
  }

  @override
  Future<void> delete(String path) async => deletes.add(path);

  @override
  Future<Uri> link(String path) async => Uri.parse('https://photos.test/$path');
}

/// Everything a test of these screens drives.
typedef YouWorld = ({
  FakeAuth auth,
  FakeYouRepository you,
  FakeMoneyRepository money,
  FakeProfilePhotoStore photos,
  FakePhotoPicker picker,
});

/// The whole app as [pumpApp] pumps it, signed in as [person], on Home,
/// with the profile photo store as [YouWorld.photos] and nobody's photo
/// saved (so no photo is fetched over the network).
Future<YouWorld> pumpYou(
  WidgetTester tester, {
  TestPerson? person,
  FakeYouRepository? you,
  Phone phone = everydayPhone,
  double textScale = 1,
}) async {
  final auth = FakeAuth.signedInAs(person ?? jordan);
  final world = (
    auth: auth,
    you: you ?? FakeYouRepository(caller: () => auth.current?.id),
    money: FakeMoneyRepository(me: () => auth.current?.id),
    photos: FakeProfilePhotoStore(),
    picker: FakePhotoPicker(photo: pickedPhoto),
  );
  usePhone(tester, phone);
  await tester.pumpWidget(
    appOnFakes(
      auth: auth,
      you: world.you,
      money: world.money,
      photoPicker: world.picker,
      timeZone: FakeTimeZone.central,
      textScale: textScale,
      extraOverrides: [
        profilePhotoStoreProvider.overrideWithValue(world.photos),
        profilePhotoPathsProvider.overrideWith((ref) async => const {}),
      ],
    ),
  );
  await tester.pumpAndSettle();
  return world;
}

/// Taps your initial in Home's top bar.
Future<void> openYouFromHome(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(HomeScreen),
      matching: find.byType(AccountButton),
    ),
  );
  await tester.pumpAndSettle();
}

/// Your profile's Edit, in its top bar.
final editButton = find.descendant(
  of: find.byType(YouScreen),
  matching: find.byType(TopBarTextButton),
);

/// From Home: Your profile, then Edit profile.
Future<void> openEdit(WidgetTester tester) async {
  await openYouFromHome(tester);
  await tester.tap(editButton);
  await tester.pumpAndSettle();
  expect(find.byType(EditProfileScreen), findsOneWidget);
}

/// [finder] on Your profile.
Finder onYou(Finder finder) =>
    find.descendant(of: find.byType(YouScreen), matching: finder);

/// [finder] on Edit profile.
Finder onEdit(Finder finder) =>
    find.descendant(of: find.byType(EditProfileScreen), matching: finder);

/// Edit profile's Save (or Saving), in its top bar.
Finder get saveButton => onEdit(
  find.byWidgetPredicate(
    (widget) => widget is TopBarTextButton && widget.confirms,
  ),
);

/// Whether Save can be pressed.
bool saveEnabled(WidgetTester tester) =>
    tester.widget<TopBarTextButton>(saveButton).onTap != null;
