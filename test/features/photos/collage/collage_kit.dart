// What the tests of making a collage share (photos-2 Part B): a past
// event's photos with pictures that are there at once, the collage's pages
// opened and picked from, and what was handed to the writer.
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/photos/collage/collage_badge.dart';
import 'package:rounds/features/photos/collage/collage_drawing.dart';
import 'package:rounds/features/photos/collage/collage_layout.dart';
import 'package:rounds/features/photos/collage/collage_picture.dart';
import 'package:rounds/features/photos/collage/collage_screen.dart';
import 'package:rounds/features/photos/collage/collage_writer.dart';
import 'package:rounds/features/photos/shared/event_photo_tile.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_share_sheet.dart';
import '../event/event_photos_kit.dart';

export '../../../support/app_harness.dart';
export '../../../support/fake_share_sheet.dart';
export '../event/event_photos_kit.dart';

/// Pictures that are there on the first frame, each photo's own size so a
/// test can tell them apart, except the paths in [broken], which fail, and in [holds].
class ReadyPictures {
  ReadyPictures._(this._images);

  static Future<ReadyPictures> make(WidgetTester tester, int count) async {
    final images = <String, ui.Image>{};
    await tester.runAsync(() async {
      for (var i = 1; i <= count; i++) {
        images['p$i'] = await createTestImage(width: 10 + i, height: 10);
      }
    });
    return ReadyPictures._(images);
  }

  final Map<String, ui.Image> _images;
  final broken = <String>{};

  /// Paths whose picture comes only once theirs is complete.
  final holds = <String, Completer<void>>{};

  ImageProvider at(Uri link) => _ReadyPicture(link.path.substring(1), this);

  /// Which photo [image] is of.
  static String idOf(ui.Image image) => 'p${image.width - 10}';
}

@immutable
class _ReadyPicture extends ImageProvider<_ReadyPicture> {
  const _ReadyPicture(this.path, this.from);

  final String path;
  final ReadyPictures from;

  @override
  Future<_ReadyPicture> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _ReadyPicture key,
    ImageDecoderCallback decode,
  ) {
    if (from.broken.contains(path)) {
      // As a picture from the network does, so it can be asked for again.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      return OneFrameImageStreamCompleter(
        Future.error(Exception('no picture at $path')),
      );
    }
    final id = path.split('/').last.split('.').first;
    final picture = ImageInfo(image: from._images[id]!.clone());
    final hold = from.holds[path];
    return OneFrameImageStreamCompleter(
      hold == null
          ? SynchronousFuture(picture)
          : hold.future.then((_) => picture),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _ReadyPicture && other.path == path && other.from == from;

  @override
  int get hashCode => Object.hash(path, from);
}

/// What the maker asked its writer for, each time.
typedef Written = ({
  CollageLayout layout,
  List<String> photos,
  CollageWords words,
});

/// Bonfire night's photos, open on the collage as the Collage button does.
class CollageBench {
  late final EventWorld world;
  late final String eventId;
  late final ReadyPictures pictures;
  final share = FakeShareSheet();
  final written = <Written>[];

  /// The file the writer hands back.
  static final file = Uint8List.fromList([1, 2, 3]);

  static Future<CollageBench> open(
    WidgetTester tester, {
    int count = 8,
    String title = 'Bonfire night',
    Phone phone = everydayPhone,
    double textScale = 1,
    FakeEventPhotos Function(FakeEventPhotos from)? photos,
    bool settle = true,
  }) async {
    final bench = CollageBench();
    final (world, id) = photosWorld(
      title: title,
      photos: (id) => photosFrom(id, count, [sam, alex]),
    );
    bench
      ..world = world
      ..eventId = id
      ..pictures = await ReadyPictures.make(tester, count);
    await pumpApp(
      tester,
      auth: world.auth,
      crew: world.crew,
      events: world.events,
      limits: world.limits,
      clock: world.clock,
      timeZone: zone,
      phone: phone,
      textScale: textScale,
      share: bench.share,
      eventPhotos: photos?.call(world.photos) ?? world.photos,
      photoImages: bench.pictures.at,
      overrides: [collageWriterProvider.overrideWithValue(bench._write)],
    );
    GoRouter.of(
      tester.element(find.byType(AppTabBar)),
    ).push(AppRoutes.collage(id)).ignore();
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
    return bench;
  }

  Future<Uint8List> _write({
    required CollageLayout layout,
    required List<ui.Image> photos,
    required CollageWords words,
    required TextStyle font,
    required TextDirection direction,
  }) async {
    written.add((
      layout: layout,
      photos: [for (final photo in photos) ReadyPictures.idOf(photo)],
      words: words,
    ));
    return file;
  }

  /// The event's photos are now [ids], heard live.
  Future<void> nowOnly(WidgetTester tester, List<String> ids) async {
    nowHas(world, eventId, [
      for (final photo in world.photos.byEvent[eventId]!)
        if (ids.contains(photo.id)) photo,
    ]);
    world.photos.heard(eventId);
    await tester.pumpAndSettle();
  }
}

Finder get collageScreen => find.byType(CollageScreen);

Finder _on(Finder finder) =>
    find.descendant(of: collageScreen, matching: finder).hitTestable();

/// The tile of the photo [id] in the grid.
Finder tileOf(String id) => find.descendant(
  of: collageScreen,
  matching: find.byWidgetPredicate(
    (widget) => widget is EventPhotoTile && widget.photo.id == id,
  ),
);

/// The number on the photo [id], or null.
int? numberOn(WidgetTester tester, String id) => tester
    .widget<CollageBadge>(
      find.descendant(of: tileOf(id), matching: find.byType(CollageBadge)),
    )
    .number;

Future<void> pick(WidgetTester tester, List<String> ids) async {
  for (final id in ids) {
    await tester.tap(tileOf(id));
    await tester.pumpAndSettle();
  }
}

Finder get cancelButton => _on(find.text(strings.topBarCancel));
Finder get nextButton => _on(find.text(strings.collageNext));
Finder get backButton => _on(find.text(strings.collageBack));
Finder get shareButton => find.byWidgetPredicate(
  (widget) => widget is AppButton && widget.label == strings.collageShare,
);
Finder get picture => find.byType(CollagePicture);

/// The collage as it stands.
CollagePicture shownIn(WidgetTester tester) => tester.widget(picture);

Future<void> next(WidgetTester tester) async {
  await tester.tap(nextButton);
  await tester.pumpAndSettle();
}
