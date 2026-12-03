import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/photos/profile_photo_store.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/settings/settings_action_row.dart';
import 'package:rounds/features/settings/settings_screen.dart';

final sam = testPeople[0];
final jordan = testPeople[1];

/// Opens Settings in [tabRoot], as Your profile's Settings row does.
Future<void> openSettings(
  WidgetTester tester, {
  String tabRoot = AppRoutes.home,
}) async {
  GoRouter.of(
    tester.element(find.byType(AppTabBar)),
  ).push(AppRoutes.settingsOn(tabRoot));
  await tester.pumpAndSettle();
}

/// [finder] on Settings only.
Finder onSettings(Finder finder) =>
    find.descendant(of: find.byType(SettingsScreen), matching: finder);

/// The switch row titled [title].
Finder switchOf(String title) => onSettings(
  find.descendant(
    of: find.widgetWithText(AppListRow, title),
    matching: find.byType(AppSwitch),
  ),
);

/// Settings' Sign out or Delete account row.
Finder actionRow(String title) =>
    onSettings(find.widgetWithText(SettingsActionRow, title));

/// The sheet's button labelled [label]: a button lays out its idle and
/// working faces together, so its words are found twice.
Finder sheetButton(String label) => find.widgetWithText(AppButton, label).first;

/// Scrolls [finder] into view, taps it and lets everything settle.
Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Profile photos in a fake Storage: each delete is recorded in [calls],
/// shared with the account fake so a test can check the order, or throws
/// [deleteFailure].
class FakePhotoStore implements ProfilePhotoStore {
  FakePhotoStore(this.calls);

  final List<String> calls;
  Object? deleteFailure;

  @override
  Future<void> delete(String path) async {
    final failure = deleteFailure;
    if (failure != null) throw failure;
    calls.add('photo:$path');
  }

  @override
  Future<Uri> link(String path) async => Uri.parse('https://photos.test/$path');

  @override
  Future<String> upload(String personId, Uint8List jpeg) async =>
      '$personId/photo.jpg';
}
