// The tile and the two grids every photo screen draws with, and the way to
// each of the photo screens (photos-1's shared groundwork).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/photos/album/photo_album_screen.dart';
import 'package:rounds/features/photos/collage/collage_screen.dart';
import 'package:rounds/features/photos/event/event_photos_screen.dart';
import 'package:rounds/features/photos/shared/event_photo_tile.dart';
import 'package:rounds/features/photos/shared/photo_grid.dart';
import 'package:rounds/features/photos/shared/photo_places.dart';
import 'package:rounds/features/photos/shared/photo_tile.dart';
import 'package:rounds/features/photos/shared/photo_tile_veil.dart';
import 'package:rounds/features/photos/viewer/open_photo.dart';
import 'package:rounds/features/photos/viewer/photo_viewer_screen.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_event_photos.dart';
import '../../../support/fake_profile_photos.dart';
import '../../event/event_test_kit.dart';

/// Pushes [screen] over Home, in the whole app.
Future<void> _open(
  WidgetTester tester,
  Widget screen, {
  FakeEventPhotos? photos,
}) async {
  await _pumpApp(tester, photos);
  unawaited(
    Navigator.of(
      tester.element(find.byType(Scaffold).last),
    ).push(MaterialPageRoute<void>(builder: (_) => Scaffold(body: screen))),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpApp(WidgetTester tester, [FakeEventPhotos? photos]) async {
  final world = EventWorld(taylor);
  await pumpApp(
    tester,
    auth: world.auth,
    crew: world.crew,
    events: world.events,
    clock: world.clock,
    timeZone: zone,
    eventPhotos: photos,
  );
}

void main() {
  testWidgets('a tile is square, shows the small copy, and its place is known '
      'while it is there', (tester) async {
    final photos = FakeEventPhotos();
    await _open(
      tester,
      PhotoPlacesScope(
        child: PhotoGrid(
          tiles: [
            for (final id in ['a', 'b', 'c', 'd'])
              EventPhotoTile(photo: photoOf(id)),
          ],
        ),
      ),
      photos: photos,
    );
    expect(photos.linksAsked.single, [
      for (final id in ['a', 'b', 'c', 'd']) 'bonfire/$id.small.jpg',
    ]);
    expect(
      tester.widget<Image>(find.byType(Image).first).image,
      TestPhoto(Uri.parse('https://photos.test/bonfire/a.small.jpg')),
    );
    final tiles = find.byType(EventPhotoTile);
    final first = tester.getRect(tiles.first);
    expect(first.width, moreOrLessEquals(first.height));
    expect(
      tester.getRect(tiles.at(1)).left - first.right,
      moreOrLessEquals(AppSpacing.space1),
    );
    expect(
      tester.getRect(tiles.at(3)).top - first.bottom,
      moreOrLessEquals(AppSpacing.space1),
    );
    final places = PhotoPlacesScope.maybeRead(tester.element(tiles.first))!;
    expect(places.of('a'), first);
    expect(places.of('nobody'), isNull);

    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await tester.pumpAndSettle();
    expect(places.of('a'), isNull);
  });

  testWidgets('a page of 300 makes only the tiles near the screen', (
    tester,
  ) async {
    await _open(
      tester,
      CustomScrollView(
        slivers: [
          SliverPhotoGrid(
            count: 300,
            tile: (_, index) => PhotoTile(key: ValueKey(index), radius: 0),
          ),
        ],
      ),
    );
    final tiles = find.byType(PhotoTile);
    expect(tiles.evaluate().length, lessThan(60));
    expect(tester.getRect(tiles.first).left, 0);
    expect(
      tester.getRect(tiles.at(1)).left - tester.getRect(tiles.first).right,
      moreOrLessEquals(PhotoAmounts.pageGap),
    );
  });

  testWidgets('+297 stays inside its tile at the largest text', (tester) async {
    await _open(
      tester,
      MediaQuery.withClampedTextScaling(
        minScaleFactor: 2,
        child: const PhotoGrid(
          columns: PhotoAmounts.chatCardColumns,
          tiles: [PhotoTile(over: PhotoTileMore(297))],
        ),
      ),
    );
    final tile = tester.getRect(find.byType(PhotoTile));
    final more = tester.getRect(find.byType(FittedBox));
    expect(find.text('+297'), findsOneWidget);
    expect(
      tile.contains(more.topLeft) && tile.contains(more.bottomRight),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tile opens its photo, and says where the tiles are', (
    tester,
  ) async {
    await _open(
      tester,
      PhotoPlacesScope(
        child: PhotoGrid(
          tiles: [
            EventPhotoTile(
              photo: photoOf('a'),
              semanticLabel: 'Sam’s photo',
              onTap: (tile) => openPhoto(tile, photoOf('a')),
            ),
          ],
        ),
      ),
      // The event has the photo: one it doesn't have closes as gone.
      photos: FakeEventPhotos(
        byEvent: {
          'bonfire': [photoOf('a')],
        },
      ),
    );
    await tester.tap(find.byType(EventPhotoTile));
    await tester.pumpAndSettle();
    final viewer = tester.widget<PhotoViewerScreen>(
      find.byType(PhotoViewerScreen),
    );
    expect((viewer.eventId, viewer.photoId), ('bonfire', 'a'));
    expect(viewer.places, isNotNull);
  });

  testWidgets('each photo screen has its way in', (tester) async {
    await _pumpApp(tester);
    final router = GoRouter.of(tester.element(find.byType(Scaffold).last));
    for (final tab in [AppRoutes.home, AppRoutes.events, AppRoutes.crew]) {
      router.go(AppRoutes.eventPhotosOn(tab, 'bonfire'));
      await tester.pumpAndSettle();
      expect(
        find.byType(EventPhotosScreen).hitTestable(),
        findsOneWidget,
        reason: tab,
      );
    }
    for (final tab in [
      AppRoutes.home,
      AppRoutes.events,
      AppRoutes.crew,
      AppRoutes.money,
    ]) {
      router.go(AppRoutes.albumOn(tab, 'usuals'));
      await tester.pumpAndSettle();
      expect(
        find.byType(PhotoAlbumScreen).hitTestable(),
        findsOneWidget,
        reason: tab,
      );
    }
    unawaited(router.push(AppRoutes.collage('bonfire')));
    await tester.pumpAndSettle();
    expect(find.byType(CollageScreen).hitTestable(), findsOneWidget);
  });
}
