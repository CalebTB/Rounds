// Photos piece 1 (the join) · An event's two pages and its Photos page:
// Bonfire night, over, in a group with Rounds+, as Alex sees it, and
// Friendsgiving, tonight, as Sam does. The pictures and the people are
// `photo_shot_kit.dart`'s.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/photos/data/event_photo.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';
import 'package:rounds/features/photos/shared/photo_tile.dart';

import '../support/app_harness.dart';
import 'board_shot.dart';
import 'event_board.dart';
import 'photo_shot_kit.dart';

/// Bonfire night with [count] photos, open on Details, or on Photos when
/// [onPhotos].
Future<BonfireShot> _bonfire(
  WidgetTester tester,
  int count, {
  bool onPhotos = true,
  PhotosPass pass = withPlus,
  List<TestPerson>? by,
}) async {
  final shot = BonfireShot(
    pass: pass,
    photos: (id) => shotPhotos(id, count, by: by),
  );
  await shot.pump(tester);
  if (onPhotos) {
    await openEventPhotos(tester, shot.id);
  } else {
    await openEvent(tester, shot.id);
  }
  return shot;
}

/// The photos' own read held, or failing with [failure].
Future<void> _waiting(
  WidgetTester tester, {
  EventPhotoFailureKind? failure,
}) async {
  final shot = BonfireShot();
  final photos = SlowEventPhotos(shot.world.photos)..photosFailure = failure;
  if (failure == null) photos.photosHold = Completer<void>();
  await shot.pump(tester, photos: photos);
  await openEventPhotos(tester, shot.id, settle: failure != null);
  if (failure != null) return;
  await pumpToFullSkeleton(tester);
}

/// Friendsgiving, tonight, in a group with Rounds+, with [count] photos
/// from Jordan and Casey.
Future<void> _tonight(
  WidgetTester tester,
  int count, {
  required bool onPhotos,
}) async {
  final board = FriendsgivingBoard();
  board.world.photos
    ..passes = {board.world.groupId: withPlus}
    ..byEvent = {
      board.id: shotPhotos(board.id, count, by: [jordan, casey]),
    };
  await loadShotPictures(tester);
  await board.pump(tester, photoImages: shotPicture);
  if (onPhotos) {
    await openEventPhotos(tester, board.id);
  } else {
    await openEvent(tester, board.id);
  }
}

/// Alex picks [picked] photos from the phone on a Bonfire night of
/// [count], each upload's last step held. Hands back the shot and the
/// holds, by photo: `n1` is the first picked.
Future<(BonfireShot, Map<String, Completer<void>>)> _adding(
  WidgetTester tester, {
  required int count,
  required int picked,
  FakeOnlineStatus? online,
  Map<String, EventPhotoFailureKind> fails = const {},
}) async {
  final files = await loadShotPictures(tester);
  final shot = BonfireShot(photos: (id) => shotPhotos(id, count));
  await shot.pump(
    tester,
    online: online,
    picker: FakePhotoPicker()
      ..several = <Uint8List>[
        for (var i = 0; i < picked; i++) files[i % files.length],
      ],
    ids: [
      for (var i = 1; i <= picked; i++) ...['k$i', 'n$i'],
    ],
  );
  await openEventPhotos(tester, shot.id);
  final store = storeOf(tester);
  final holds = {
    for (var i = 1; i <= picked; i++)
      'n$i': store.holds['finish n$i'] = Completer<void>(),
  };
  for (final MapEntry(key: photo, value: kind) in fails.entries) {
    store.fails['start $photo'] = [kind];
  }
  await addFromPhone(tester);
  return (shot, holds);
}

/// Eight picked onto 24, five of them up: 29 photos, and three on their
/// way.
Future<void> _uploading(WidgetTester tester) async {
  final (shot, holds) = await _adding(tester, count: 24, picked: 8);
  final mine = <EventPhoto>[];
  for (var i = 1; i <= 5; i++) {
    mine.insert(
      0,
      EventPhoto(
        id: 'n$i',
        eventId: shot.id,
        userId: alex.id,
        width: 1536,
        height: 2048,
        addedAt: noonInCentral.toUtc(),
      ),
    );
    shot.nowHas([...mine, ...shotPhotos(shot.id, 24)]);
    holds['n$i']!.complete();
    await tester.pumpAndSettle();
  }
}

final photos1EventShots = [
  BoardShot(
    board: 'V2EventDetails',
    dark: 'DarkV2EventDetails',
    open: (tester) => _bonfire(tester, 24, onPhotos: false),
  ),
  BoardShot(
    board: 'V2PhotosAll',
    dark: 'DarkV2PhotosAll',
    open: (tester) => _bonfire(tester, 24),
  ),
  BoardShot(
    board: 'V2PhotosScrolled',
    dark: 'DarkV2PhotosScrolled',
    open: (tester) async {
      await _bonfire(tester, 24);
      await tester.drag(
        onEvent(find.byType(PhotoTile)).at(7),
        const Offset(0, -330),
      );
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2PhotosFew',
    dark: 'DarkV2PhotosFew',
    open: (tester) => _bonfire(tester, 3, by: [sam, alex, sam]),
  ),
  BoardShot(
    board: 'V2PhotosEmpty',
    dark: 'DarkV2PhotosEmpty',
    open: (tester) => _bonfire(tester, 0),
  ),
  BoardShot(
    board: 'V2PhotosLoading',
    dark: 'DarkV2PhotosLoading',
    open: _waiting,
  ),
  BoardShot(
    board: 'V2PhotosError',
    dark: 'DarkV2PhotosError',
    open: (tester) => _waiting(tester, failure: EventPhotoFailureKind.offline),
  ),
  BoardShot(
    board: 'V2EventDetailsUpcoming',
    dark: 'DarkV2EventDetailsUpcoming',
    open: (tester) => _tonight(tester, 3, onPhotos: false),
  ),
  BoardShot(
    board: 'V2PhotosLiveEmpty',
    dark: 'DarkV2PhotosLiveEmpty',
    open: (tester) => _tonight(tester, 0, onPhotos: true),
  ),
  BoardShot(
    board: 'V2PhotosUpcoming',
    dark: 'DarkV2PhotosUpcoming',
    open: (tester) => _tonight(tester, 3, onPhotos: true),
  ),
  BoardShot(
    board: 'V2PhotosAdd',
    dark: 'DarkV2PhotosAdd',
    open: (tester) async {
      await _bonfire(tester, 0);
      await tester.tap(
        onEvent(find.widgetWithText(AppButton, strings.photosEventAddPhotos)),
      );
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2PhotosUploading',
    dark: 'DarkV2PhotosUploading',
    open: _uploading,
  ),
  BoardShot(
    board: 'V2PhotosUploadingEvent',
    dark: 'DarkV2PhotosUploadingEvent',
    open: (tester) async {
      await _uploading(tester);
      await tester.tap(switchHalf(strings.photosEventDetails));
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2PhotosFailed',
    dark: 'DarkV2PhotosFailed',
    open: (tester) => _adding(
      tester,
      count: 30,
      picked: 2,
      fails: {
        'n1': EventPhotoFailureKind.refused,
        'n2': EventPhotoFailureKind.refused,
      },
    ),
  ),
  BoardShot(
    board: 'V2PhotosOffline',
    dark: 'DarkV2PhotosOffline',
    open: (tester) => _adding(
      tester,
      count: 24,
      picked: 3,
      online: FakeOnlineStatus(online: false),
    ),
  ),
  BoardShot(
    board: 'V2PhotosFull',
    dark: 'DarkV2PhotosFull',
    open: (tester) => _bonfire(tester, 300, by: testPeople),
  ),
  BoardShot(
    board: 'V2PhotosLocked',
    dark: 'DarkV2PhotosLocked',
    open: (tester) => _bonfire(tester, 0, pass: neverPlus),
  ),
  BoardShot(
    board: 'V2PhotosLapsed',
    dark: 'DarkV2PhotosLapsed',
    open: (tester) => _bonfire(tester, 24, pass: shotLapsed),
  ),
];
