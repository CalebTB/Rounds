// Photos piece 2 · Part C · An event's cover on the event itself: before
// it, while it is on and after it, the host's menus and choosing one, and
// a free group's. Friendsgiving is Jordan's and Bonfire night Sam's, as on
// the boards. The pictures and the people are `photo_shot_kit.dart`'s.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';

import '../features/photos/cover/cover_test_kit.dart'
    show more, openFromMore, tapFor;
import '../features/photos/viewer/photo_viewer_kit.dart' show pumpFor;
import '../support/app_harness.dart';
import 'board_shot.dart';
import 'event_board.dart';
import 'photo_shot_kit.dart';

/// Friendsgiving in a group with Rounds+ unless [pass] says, as [me] sees
/// it (Sam, a guest, unless said), with [count] photos from Jordan and
/// Casey, the first its cover when [covered], open on Details, or on
/// Photos when [onPhotos]. It is still three days away unless [today].
/// The phone's photos hand over the friends.
Future<FriendsgivingBoard> _friendsgiving(
  WidgetTester tester, {
  TestPerson? me,
  PhotosPass pass = withPlus,
  int count = 1,
  bool covered = true,
  bool today = false,
  bool onPhotos = false,
}) async {
  final board = FriendsgivingBoard(me: me);
  final world = board.world;
  if (!today) {
    world.clock.current = noonInCentral.subtract(const Duration(days: 3));
  }
  world.photos
    ..passes = {world.groupId: pass}
    ..byEvent = {
      board.id: shotPhotos(board.id, count, by: [jordan, casey]),
    };
  if (covered) world.photos.cover(board.id, 'p1');
  final files = await loadShotPictures(tester);
  await board.pump(
    tester,
    photoImages: shotPicture,
    photoPicker: FakePhotoPicker(photo: files[1]),
    photoShrinker: const ShotShrinker(),
    ids: ['k1', 'n1'],
  );
  if (onPhotos) {
    await openEventPhotos(tester, board.id);
  } else {
    await openEvent(tester, board.id);
  }
  return board;
}

/// The host's More up.
Future<void> _menu(WidgetTester tester) async {
  await tester.tap(more);
  await tester.pumpAndSettle();
}

/// Bonfire night, over, with its 24 photos and the fourth its cover, as
/// [me] sees it (Alex unless said), open on Details, or on Photos when
/// [onPhotos]. A free group's has the cover alone.
Future<BonfireShot> _bonfire(
  WidgetTester tester, {
  TestPerson? me,
  bool free = false,
  bool covered = true,
  bool onPhotos = false,
}) async {
  final shot = BonfireShot(
    me: me,
    pass: free ? neverPlus : withPlus,
    photos: (id) =>
        free ? shotPhotos(id, 4).skip(3).toList() : shotPhotos(id, 24),
  );
  if (covered) shot.world.photos.cover(shot.id, 'p4');
  await shot.pump(tester);
  if (onPhotos) {
    await openEventPhotos(tester, shot.id);
  } else {
    await openEvent(tester, shot.id);
  }
  return shot;
}

/// Casey's photo, the fourth, open as Sam, who hosted, with its menu up.
Future<void> _photoMenu(WidgetTester tester, {required bool covered}) async {
  await _bonfire(tester, me: sam, covered: covered, onPhotos: true);
  await tester.tap(tiles.at(3));
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel(strings.photoOpenMore));
  await tester.pumpAndSettle();
}

final photos2CoverShots = [
  BoardShot(
    board: 'V2EventCoverUpcoming',
    dark: 'DarkV2EventCoverUpcoming',
    open: _friendsgiving,
  ),
  BoardShot(
    board: 'V2EventCoverUpcomingPhotos',
    dark: 'DarkV2EventCoverUpcomingPhotos',
    open: (tester) => _friendsgiving(tester, onPhotos: true),
  ),
  BoardShot(
    board: 'V2EventCoverToday',
    dark: 'DarkV2EventCoverToday',
    open: (tester) => _friendsgiving(tester, count: 3, today: true),
  ),
  BoardShot(
    board: 'V2EventCoverTodayPhotos',
    dark: 'DarkV2EventCoverTodayPhotos',
    open: (tester) =>
        _friendsgiving(tester, count: 3, today: true, onPhotos: true),
  ),
  BoardShot(
    board: 'V2EventCoverScrolled',
    dark: 'DarkV2EventCoverScrolled',
    open: (tester) async {
      await _friendsgiving(tester, count: 3, today: true);
      await tester.drag(
        onEvent(find.text(strings.eventDirections)),
        const Offset(0, -190),
      );
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2EventMenuUpcoming',
    dark: 'DarkV2EventMenuUpcoming',
    open: (tester) async {
      await _friendsgiving(tester, me: jordan, count: 0, covered: false);
      await _menu(tester);
    },
  ),
  BoardShot(
    board: 'V2CoverUploading',
    dark: 'DarkV2CoverUploading',
    open: (tester) async {
      await _friendsgiving(tester, me: jordan, count: 0, covered: false);
      storeOf(tester).holds['finish n1'] = Completer<void>();
      await openFromMore(tester, strings.eventCoverTitle);
    },
  ),
  BoardShot(
    board: 'V2CoverFailed',
    dark: 'DarkV2CoverFailed',
    open: (tester) async {
      await _friendsgiving(tester, me: jordan, count: 0, covered: false);
      storeOf(tester).fails['start n1 as cover'] = [
        EventPhotoFailureKind.refused,
      ];
      await openFromMore(tester, strings.eventCoverTitle);
    },
  ),
  BoardShot(
    board: 'V2CoverChange',
    dark: 'DarkV2CoverChange',
    open: (tester) async {
      await _friendsgiving(tester, me: jordan);
      await openFromMore(tester, strings.eventCoverTitle);
    },
  ),
  BoardShot(
    board: 'V2CoverFromEvent',
    dark: 'DarkV2CoverFromEvent',
    open: (tester) async {
      await _friendsgiving(tester, me: jordan, count: 3, today: true);
      await openFromMore(tester, strings.eventCoverTitle);
      await tester.tap(find.text(strings.eventCoverChooseEvent));
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsLabel(strings.eventCoverPhotoLabel(2, 3)),
      );
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2CoverRemoved',
    dark: 'DarkV2CoverRemoved',
    open: (tester) async {
      await _friendsgiving(tester, me: jordan);
      await openFromMore(tester, strings.eventCoverTitle);
      await tapFor(tester, find.text(strings.eventCoverRemove));
      await pumpFor(tester, AppDurations.durationBase);
    },
  ),
  BoardShot(
    board: 'V2FreeEventCover',
    dark: 'DarkV2FreeEventCover',
    open: (tester) => _friendsgiving(tester, me: jordan, pass: neverPlus),
  ),
  BoardShot(
    board: 'V2FreeCoverChange',
    dark: 'DarkV2FreeCoverChange',
    open: (tester) async {
      await _friendsgiving(tester, me: jordan, pass: neverPlus);
      await openFromMore(tester, strings.eventCoverTitle);
    },
  ),
  BoardShot(
    board: 'V2FreePastCover',
    dark: 'DarkV2FreePastCover',
    open: (tester) => _bonfire(tester, free: true),
  ),
  BoardShot(board: 'V2EventCover', dark: 'DarkV2EventCover', open: _bonfire),
  BoardShot(
    board: 'V2EventCoverPhotos',
    dark: 'DarkV2EventCoverPhotos',
    open: (tester) => _bonfire(tester, onPhotos: true),
  ),
  BoardShot(
    board: 'V2EventMenuPast',
    dark: 'DarkV2EventMenuPast',
    open: (tester) async {
      await _bonfire(tester, me: sam);
      await _menu(tester);
    },
  ),
  BoardShot(
    board: 'V2CoverPick',
    dark: 'DarkV2CoverPick',
    open: (tester) async {
      await _bonfire(tester, me: sam);
      await openFromMore(tester, strings.eventCoverTitle);
    },
  ),
  BoardShot(
    board: 'V2PhotoMenuCover',
    dark: 'DarkV2PhotoMenuCover',
    open: (tester) => _photoMenu(tester, covered: false),
  ),
  BoardShot(
    board: 'V2PhotoMenuCovered',
    dark: 'DarkV2PhotoMenuCovered',
    open: (tester) => _photoMenu(tester, covered: true),
  ),
];
