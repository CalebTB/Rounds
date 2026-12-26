// Photos piece 1 (the join) · One photo open: Bonfire night's 24, the
// first one Sam's and the sixth Alex's own, opened from the event's
// Photos page as Alex unless a shot says. The pictures and the people are
// `photo_shot_kit.dart`'s.
import 'package:flutter/gestures.dart'
    show kDoubleTapMinTime, kDoubleTapTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/photo_save/photo_saver.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/photos/viewer/photo_open_button.dart';
import 'package:rounds/features/photos/viewer/photo_picture.dart';
import 'package:rounds/features/photos/viewer/photo_viewer_screen.dart';

import '../features/photos/viewer/photo_viewer_kit.dart' show pumpFor;
import '../support/app_harness.dart';
import 'board_shot.dart';
import 'photo_shot_kit.dart';

/// Bonfire night's Photos page as [me] sees it, with the photo at
/// [position], counted from 1, open and at rest.
Future<BonfireShot> _open(
  WidgetTester tester, {
  int position = 1,
  TestPerson? me,
  bool saveAllowed = true,
}) async {
  final shot = BonfireShot(me: me, photos: (id) => shotPhotos(id, 24));
  if (!saveAllowed) shot.saver.outcome = PhotoSaveOutcome.notAllowed;
  await shot.pump(tester);
  await openEventPhotos(tester, shot.id);
  await tester.tap(tiles.at(position - 1));
  await tester.pumpAndSettle();
  return shot;
}

/// The same, with the photo's menu up.
Future<BonfireShot> _menu(
  WidgetTester tester, {
  int position = 1,
  TestPerson? me,
}) async {
  final shot = await _open(tester, position: position, me: me);
  await tester.tap(find.bySemanticsLabel(strings.photoOpenMore));
  await tester.pumpAndSettle();
  return shot;
}

/// The menu's [row] tapped, as [me]: the sheet that asks first.
Future<BonfireShot> _asks(
  WidgetTester tester,
  String row, {
  TestPerson? me,
}) async {
  final shot = await _menu(tester, me: me);
  await tester.tap(find.text(row));
  await tester.pumpAndSettle();
  return shot;
}

/// The sheet's own [button] tapped: the photo is gone from the event, and
/// the page under says so.
Future<void> _done(WidgetTester tester, String button, {TestPerson? me}) async {
  final shot = await _asks(tester, button, me: me);
  shot.nowHas(shotPhotos(shot.id, 24).skip(1).toList());
  await tester.tap(find.widgetWithText(AppButton, button));
  await pumpFor(tester, AppDurations.durationBase * 3);
}

final photos1ViewerShots = [
  BoardShot(board: 'V2PhotoOpen', dark: 'DarkV2PhotoOpen', open: _open),
  BoardShot(
    board: 'V2PhotoWide',
    dark: 'DarkV2PhotoWide',
    open: (tester) => _open(tester, position: 4),
  ),
  BoardShot(
    board: 'V2PhotoZoom',
    dark: 'DarkV2PhotoZoom',
    open: (tester) async {
      await _open(tester);
      final middle = tester.getCenter(
        find.descendant(
          of: find.byType(PhotoViewerScreen),
          matching: find.byType(PhotoPicture),
        ),
      );
      await tester.tapAt(middle);
      await tester.pump(kDoubleTapMinTime);
      await tester.tapAt(middle);
      await tester.pumpAndSettle(kDoubleTapTimeout);
    },
  ),
  BoardShot(
    board: 'V2PhotoSaved',
    dark: 'DarkV2PhotoSaved',
    open: (tester) async {
      await _open(tester);
      await tester.tap(
        find.widgetWithText(PhotoOpenButton, strings.photoOpenSave),
      );
      await pumpFor(tester, AppDurations.durationBase * 3);
    },
  ),
  BoardShot(
    board: 'V2PhotoSaveOff',
    dark: 'DarkV2PhotoSaveOff',
    open: (tester) async {
      await _open(tester, saveAllowed: false);
      await tester.tap(
        find.widgetWithText(PhotoOpenButton, strings.photoOpenSave),
      );
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2PhotoMenuOwn',
    dark: 'DarkV2PhotoMenuOwn',
    open: (tester) => _menu(tester, position: 6),
  ),
  BoardShot(
    board: 'V2PhotoMenu',
    dark: 'DarkV2PhotoMenu',
    open: (tester) => _menu(tester, me: jordan),
  ),
  BoardShot(
    board: 'V2PhotoMenuOther',
    dark: 'DarkV2PhotoMenuOther',
    open: _menu,
  ),
  BoardShot(
    board: 'V2PhotoRemove',
    dark: 'DarkV2PhotoRemove',
    open: (tester) => _asks(tester, strings.photoOpenRemove, me: jordan),
  ),
  BoardShot(
    board: 'V2PhotoRemoved',
    dark: 'DarkV2PhotoRemoved',
    open: (tester) => _done(tester, strings.photoOpenRemove, me: jordan),
  ),
  BoardShot(
    board: 'V2PhotoReport',
    dark: 'DarkV2PhotoReport',
    open: (tester) => _asks(tester, strings.photoOpenReport),
  ),
  BoardShot(
    board: 'V2PhotoReported',
    dark: 'DarkV2PhotoReported',
    open: (tester) => _done(tester, strings.photoOpenReport),
  ),
  BoardShot(
    board: 'V2PhotoGone',
    dark: 'DarkV2PhotoGone',
    open: (tester) async {
      final shot = await _open(tester);
      shot.nowHas(shotPhotos(shot.id, 24).skip(1).toList());
      shot.world.photos.heard(shot.id);
      await pumpFor(tester, AppDurations.durationBase * 3);
    },
  ),
];
