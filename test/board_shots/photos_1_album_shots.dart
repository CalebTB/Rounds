// Photos piece 1 (the join) · The group album: The Usuals' 85 photos from
// 4 events over two years, as Taylor sees it, from the Crew tab, from
// Group settings and open. The pictures are `photo_shot_kit.dart`'s.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/photos/album/album_year_chips.dart';
import 'package:rounds/features/photos/data/photo_album.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';

import '../features/crew/crew_test_kit.dart' show openCrew;
import '../features/manage/manage_test_kit.dart' show openManage;
import '../features/photos/album/album_test_kit.dart';
import '../support/app_harness.dart';
import 'board_shot.dart';
import 'photo_shot_kit.dart'
    show loadShotPictures, pumpToFullSkeleton, shotLapsed, shotPicture;

/// The Usuals with [album] (the boards' unless said) and its Rounds+, the
/// app pumped with the pictures read.
Future<AlbumWorld> _usuals(
  WidgetTester tester, {
  PhotoAlbum? album,
  PhotosPass? pass,
}) async {
  final world = AlbumWorld(album: album ?? boardAlbum, pass: pass);
  await loadShotPictures(tester);
  await pumpApp(
    tester,
    auth: world.world.auth,
    crew: world.world.crew,
    events: world.world.events,
    clock: world.world.clock,
    timeZone: zone,
    eventPhotos: world.photos,
    photoImages: shotPicture,
  );
  return world;
}

/// The album, open in Crew.
Future<void> _album(
  WidgetTester tester, {
  PhotoAlbum? album,
  PhotosPass? pass,
}) async {
  final world = await _usuals(tester, album: album, pass: pass);
  await world.open(tester);
}

final photos1AlbumShots = [
  BoardShot(
    board: 'V2AlbumCrew',
    dark: 'DarkV2AlbumCrew',
    open: (tester) async {
      await _usuals(tester);
      await openCrew(tester);
    },
  ),
  BoardShot(board: 'V2Album', dark: 'DarkV2Album', open: _album),
  BoardShot(
    board: 'V2AlbumYear',
    dark: 'DarkV2AlbumYear',
    open: (tester) async {
      await _album(tester);
      await tester.tap(
        find.descendant(
          of: onAlbum(find.byType(AlbumYearChips)),
          matching: find.widgetWithText(Pressable, '2026'),
        ),
      );
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2AlbumEmpty',
    dark: 'DarkV2AlbumEmpty',
    open: (tester) => _album(tester, album: const PhotoAlbum([])),
  ),
  BoardShot(
    board: 'V2AlbumLoading',
    dark: 'DarkV2AlbumLoading',
    open: (tester) async {
      final world = await _usuals(tester);
      world.photos.hold = Completer<void>();
      await world.open(tester, settle: false);
      await pumpToFullSkeleton(tester);
    },
  ),
  BoardShot(
    board: 'V2AlbumManage',
    dark: 'DarkV2AlbumManage',
    open: (tester) async {
      await _usuals(tester);
      await openManage(tester);
    },
  ),
  BoardShot(
    board: 'V2AlbumLapsed',
    dark: 'DarkV2AlbumLapsed',
    open: (tester) => _album(tester, pass: shotLapsed),
  ),
];
