// What the open photo's tests share: a grid of an event's photos pushed
// over Home in the whole app, on fakes, and the ways to read the screen.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/photo_save/photo_save_providers.dart';
import 'package:rounds/core/photo_save/photo_saver.dart';
import 'package:rounds/core/widgets/toast/toast_view.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/photos/data/event_photo.dart';
import 'package:rounds/features/photos/data/event_photo_providers.dart';
import 'package:rounds/features/photos/shared/event_photo_tile.dart';
import 'package:rounds/features/photos/shared/photo_grid.dart';
import 'package:rounds/features/photos/shared/photo_places.dart';
import 'package:rounds/features/photos/viewer/open_photo.dart';
import 'package:rounds/features/photos/viewer/photo_open_bars.dart';
import 'package:rounds/features/photos/viewer/photo_picture.dart';
import 'package:rounds/features/photos/viewer/photo_viewer_screen.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_event_photo_store.dart';
import '../../../support/fake_event_photos.dart';
import '../../../support/fake_share_sheet.dart';
import '../../event/event_test_kit.dart';

/// Saving to the phone, in memory: each photo saved, by the name it was
/// given. [outcome] is what the phone says; with [fails] set it couldn't
/// keep the photo.
class FakePhotoSaver implements PhotoSaver {
  PhotoSaveOutcome outcome = PhotoSaveOutcome.saved;
  bool fails = false;
  final saved = <String, Uint8List>{};
  int tries = 0;
  int settingsOpened = 0;

  @override
  Future<PhotoSaveOutcome> save(Uint8List jpeg, {required String name}) async {
    tries++;
    if (fails) throw const PhotoSaveFailure();
    if (outcome == PhotoSaveOutcome.saved) saved[name] = jpeg;
    return outcome;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;
}

/// Bonfire night, Jordan's, in The Usuals, which Sam owns, with three
/// photos, newest first: Sam's `a`, Taylor's `b`, Jordan's `c`.
class ViewerKit {
  ViewerKit(TestPerson me) : world = EventWorld(me) {
    eventId = world.friendsgiving(title: 'Bonfire night');
    list = [
      photoOf('a', eventId: eventId, userId: sam.id),
      photoOf('b', eventId: eventId, userId: taylor.id, minutesAgo: 18),
      photoOf('c', eventId: eventId, userId: jordan.id, minutesAgo: 40),
    ];
    photos = FakeEventPhotos(byEvent: {eventId: list});
  }

  final EventWorld world;
  late final String eventId;
  late final List<EventPhoto> list;
  late final FakeEventPhotos photos;

  /// The app's own photo store, on the harness's fake.
  late final FakeEventPhotoStore store;
  final share = FakeShareSheet();
  final saver = FakePhotoSaver();
}

/// Pumps the app as [me], Taylor unless told, with the event's photos in
/// a grid over Home. [realSaver] leaves saving to the app's own saver,
/// which has no phone under it in a test.
Future<ViewerKit> pumpPhotoGrid(
  WidgetTester tester, {
  TestPerson? me,
  Phone phone = everydayPhone,
  double textScale = 1,
  bool realSaver = false,
}) async {
  final kit = ViewerKit(me ?? taylor);
  await pumpApp(
    tester,
    auth: kit.world.auth,
    crew: kit.world.crew,
    events: kit.world.events,
    clock: kit.world.clock,
    timeZone: zone,
    eventPhotos: kit.photos,
    share: kit.share,
    phone: phone,
    textScale: textScale,
    overrides: [
      if (!realSaver) photoSaverProvider.overrideWithValue(kit.saver),
    ],
  );
  kit.store =
      ProviderScope.containerOf(
            tester.element(find.byType(Scaffold).last),
          ).read(eventPhotoStoreProvider)
          as FakeEventPhotoStore;
  unawaited(
    Navigator.of(tester.element(find.byType(Scaffold).last)).push(
      MaterialPageRoute<void>(
        // Its own toasts, as the tabs' screens have the shell's.
        builder: (_) => Scaffold(
          body: ToastHost(
            child: SafeArea(
              child: PhotoPlacesScope(
                child: PhotoGrid(
                  tiles: [
                    for (final photo in kit.list)
                      EventPhotoTile(
                        photo: photo,
                        semanticLabel: 'Photo ${photo.id}',
                        onTap: (tile) => openPhoto(tile, photo),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return kit;
}

/// The same, with the photo [id] open and at rest.
Future<ViewerKit> pumpOpenPhoto(
  WidgetTester tester, {
  String id = 'a',
  TestPerson? me,
  Phone phone = everydayPhone,
  double textScale = 1,
  bool realSaver = false,
}) async {
  final kit = await pumpPhotoGrid(
    tester,
    me: me,
    phone: phone,
    textScale: textScale,
    realSaver: realSaver,
  );
  await tester.tap(tileOf(kit, id));
  await tester.pumpAndSettle();
  return kit;
}

Finder tileOf(ViewerKit kit, String id) => find.byWidgetPredicate(
  (widget) => widget is EventPhotoTile && widget.photo.id == id,
);

final viewer = find.byType(PhotoViewerScreen);

/// Every drawing of a photo in the open photo: its page's, and after it
/// the one on its way, while there is one.
final pictures = find.descendant(
  of: viewer,
  matching: find.byType(PhotoPicture),
);

/// How much of the controls shows, 0 to 1.
double controlsShown(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find
          .ancestor(
            of: find.byType(PhotoOpenTopBar),
            matching: find.byType(FadeTransition),
          )
          .first,
    )
    .opacity
    .value;

/// A toast's words, wherever it shows.
Finder toast(String words) =>
    find.descendant(of: find.byType(AppToastView), matching: find.text(words));

/// Pumps frames for [time], for what a settle would wait too long for: a
/// toast is still showing after it.
Future<void> pumpFor(WidgetTester tester, Duration time) async {
  const frame = Duration(milliseconds: 50);
  for (var passed = Duration.zero; passed < time; passed += frame) {
    await tester.pump(frame);
  }
}
