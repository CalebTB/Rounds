// An event's Photos page (photos-1 Part B; the plan's "Done when" 1: "a
// member adds photos, and another sees them in seconds"): the photos and
// the line over them, none yet, loading and failing, adding from the
// phone, and what this phone's photos are doing: uploading, waiting for a
// signal, failed, refused, and the event full.
import 'dart:async';

import 'package:flutter/widgets.dart' show Opacity;
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/photos/photo_picker.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/photos/collage/collage_screen.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/core/theme/event_pages_amounts.dart';
import 'package:rounds/features/photos/event/event_pages_bar.dart';
import 'package:rounds/features/photos/event/event_photo_entry_tile.dart';
import 'package:rounds/features/photos/event/event_photos_states.dart';
import 'package:rounds/features/photos/event/event_photos_status.dart';
import 'package:rounds/features/photos/event/photo_ring.dart';
import 'package:rounds/features/photos/locked/photos_lapsed_line.dart';
import 'package:rounds/features/photos/shared/event_photo_tile.dart';

import '../../../support/app_harness.dart';
import '../../../support/real_font.dart';
import 'event_photos_kit.dart';

/// The ids of the photos on the page that everyone sees, first to last.
List<String> _shown(WidgetTester tester) => [
  for (final tile in tester.widgetList<EventPhotoTile>(
    onEvent(find.byType(EventPhotoTile)),
  ))
    tile.photo.id,
];

/// Draws frames, with no time passing, until the page shows [count]
/// photos: a live change is read before the grid is built again.
Future<void> _pumpUntilShown(WidgetTester tester, int count) async {
  for (var i = 0; i < 10 && _shown(tester).length != count; i++) {
    await tester.pump();
  }
  expect(_shown(tester), hasLength(count));
}

/// How much of a photo's tile shows in the grid, 0 to 1.
double _showing(WidgetTester tester, String photoId) => tester
    .widget<Opacity>(
      find
          .ancestor(
            of: onEvent(
              find.byWidgetPredicate(
                (widget) =>
                    widget is EventPhotoTile && widget.photo.id == photoId,
              ),
            ),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

/// The rings on this phone's tiles, first to last: how full each is.
List<double> _rings(WidgetTester tester) => [
  for (final ring in tester.widgetList<PhotoRing>(
    find.descendant(
      of: onEvent(find.byType(EventPhotoEntryTile)),
      matching: find.byType(PhotoRing),
    ),
  ))
    ring.filled,
];

/// The tiles of photos from this phone, on their way or just up.
Finder get _mine => onEvent(
  find.byWidgetPredicate(
    (widget) => widget is EventPhotoEntryTile && widget.entry.fromThisPhone,
  ),
);

Finder _card(String title) => find.descendant(
  of: onEvent(find.byType(EventPhotosStatus)),
  matching: find.text(title),
);

Finder _cardButton(String label) => find.descendant(
  of: onEvent(find.byType(EventPhotosStatus)),
  matching: find.byWidgetPredicate(
    (widget) => widget is AppButton && widget.label == label,
  ),
);

FakePhotoPicker _picker(int photos) =>
    FakePhotoPicker()
      ..several = [for (var i = 0; i < photos; i++) testPhotoBytes];

void main() {
  setUpAll(loadRoboto);

  group('the photos', () {
    testWidgets('show newest first under how many from whom, with Add at '
        'the end of the line', (tester) async {
      final (world, id) = photosWorld(
        photos: (id) => photosFrom(id, 3, [sam, alex, sam]),
      );
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);

      expect(onEvent(find.text('3 photos from Sam and you')), findsOneWidget);
      expect(addButton, findsOneWidget);
      expect(_shown(tester), ['p1', 'p2', 'p3']);
      expect(onEvent(find.byType(EventPhotosStatus)), findsNothing);
      // Edge to edge, three across.
      final first = tester.getRect(tiles.at(0));
      final third = tester.getRect(tiles.at(2));
      final page = tester.getRect(photosPage);
      expect(first.left, page.left);
      expect(third.right, closeTo(page.right, 0.5));
      expect(first.top, third.top);
    });

    testWidgets('say whose each is to a screen reader', (tester) async {
      final (world, id) = photosWorld(
        photos: (id) => photosFrom(id, 2, [sam, alex]),
      );
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      expect(
        [
          for (final tile in tester.widgetList<EventPhotoTile>(
            onEvent(find.byType(EventPhotoTile)),
          ))
            tile.semanticLabel,
        ],
        [strings.photosEventPhoto('Sam'), strings.photosEventPhotoYours],
      );
    });

    testWidgets('a friend’s new photo shows in seconds, first, without '
        'being asked for', (tester) async {
      final (world, id) = photosWorld(photos: (id) => photosFrom(id, 2, [sam]));
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      expect(_shown(tester), ['p1', 'p2']);

      nowHas(world, id, [
        photoOf('new', eventId: id, userId: jordan.id),
        ...photosFrom(id, 2, [sam]),
      ]);
      world.photos.heard(id);
      await tester.pumpAndSettle();
      expect(_shown(tester), ['new', 'p1', 'p2']);
      expect(
        onEvent(find.text('3 photos from Jordan and Sam')),
        findsOneWidget,
      );
      expect(switchHalf(strings.photosEventPageCount(3)), findsOneWidget);
    });

    testWidgets('one that comes while the page is scrolled down waits, so '
        'the row being looked at never moves, and lands back at the top', (
      tester,
    ) async {
      final (world, id) = photosWorld(
        photos: (id) => photosFrom(id, 30, [sam]),
      );
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      await tester.drag(photosPage, const Offset(0, -400));
      await tester.pumpAndSettle();
      final looked = _shown(tester);
      final place = tester.getTopLeft(tiles.first);

      nowHas(world, id, [
        photoOf('new', eventId: id, userId: jordan.id),
        ...photosFrom(id, 30, [sam]),
      ]);
      world.photos.heard(id);
      await tester.pumpAndSettle();
      expect(_shown(tester), looked);
      expect(tester.getTopLeft(tiles.first), place);

      await tester.drag(photosPage, const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(_shown(tester).first, 'new');
      expect(
        onEvent(find.text('31 photos from Jordan and Sam')),
        findsOneWidget,
      );
    });
  });

  group('with none yet', () {
    testWidgets('a past event says so and offers Add photos, which opens '
        'the sheet', (tester) async {
      final (world, id) = photosWorld();
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);

      expect(onEvent(find.byType(EventPhotosEmpty)), findsOneWidget);
      expect(onEvent(find.text(strings.photosEventEmptyTitle)), findsOneWidget);
      expect(onEvent(find.text(strings.photosEventEmptyPast)), findsOneWidget);
      expect(tiles, findsNothing);

      await tester.tap(pageButton(strings.photosEventAddPhotos));
      await tester.pumpAndSettle();
      final sheet = find.byType(AppSheetPanel);
      expect(
        find.descendant(
          of: sheet,
          matching: find.text(strings.photosEventAddPhotos),
        ),
        findsOneWidget,
      );
      expect(
        find.text(strings.photosEventSheetLine('Bonfire night')),
        findsOneWidget,
      );
      expect(find.text(strings.photosEventChoose), findsOneWidget);
      expect(
        find.text(strings.photosEventChooseNote(PhotoAmounts.pickedAtOnce)),
        findsOneWidget,
      );
      expect(find.text(strings.photosEventTake), findsOneWidget);
    });

    testWidgets('an event still to come says photos can go up as the night '
        'goes on', (tester) async {
      final (world, id) = photosWorld(upcoming: true);
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      expect(onEvent(find.text(strings.photosEventEmptyLive)), findsOneWidget);
      expect(pageButton(strings.photosEventAddPhotos), findsOneWidget);
    });
  });

  group('reading', () {
    testWidgets('while the photos load the page shows their shape', (
      tester,
    ) async {
      final (world, id) = photosWorld(photos: (id) => photosFrom(id, 3, [sam]));
      final photos = SlowEventPhotos(world.photos)
        ..photosHold = Completer<void>();
      await pumpPhotos(tester, world, photos: photos);
      await openEventPhotos(tester, id, settle: false);
      await tester.pump();
      await tester.pump();
      expect(onEvent(find.byType(EventPhotosLoading)), findsOneWidget);
      expect(pageSwitch, findsOneWidget);
      expect(onEvent(find.byType(EventPhotoTile)), findsNothing);

      photos.photosHold!.complete();
      await tester.pumpAndSettle();
      expect(onEvent(find.byType(EventPhotosLoading)), findsNothing);
      expect(_shown(tester), ['p1', 'p2', 'p3']);
    });

    testWidgets('when they can’t be read it says so, and Try again reads '
        'them', (tester) async {
      final (world, id) = photosWorld(photos: (id) => photosFrom(id, 3, [sam]));
      final photos = SlowEventPhotos(world.photos)
        ..photosFailure = EventPhotoFailureKind.offline;
      await pumpPhotos(tester, world, photos: photos);
      await openEventPhotos(tester, id);

      expect(onEvent(find.byType(EventPhotosError)), findsOneWidget);
      expect(onEvent(find.text(strings.photosEventErrorTitle)), findsOneWidget);
      expect(
        onEvent(find.text(strings.photosEventErrorMessage)),
        findsOneWidget,
      );
      // The Details are still there.
      await tester.tap(switchHalf(strings.photosEventDetails));
      await tester.pumpAndSettle();
      expectOnDetails(tester);
      await tester.tap(switchHalf(strings.photosEventPage));
      await tester.pumpAndSettle();

      photos.photosFailure = null;
      await tester.tap(pageButton(strings.photosEventTryAgain));
      await tester.pumpAndSettle();
      expect(onEvent(find.byType(EventPhotosError)), findsNothing);
      expect(_shown(tester), ['p1', 'p2', 'p3']);
    });
  });

  group('adding', () {
    testWidgets('Choose from your phone asks the phone’s picker for up to '
        '20, and the photos show at once, on their way, the last picked '
        'first', (tester) async {
      final (world, id) = photosWorld(photos: (id) => photosFrom(id, 2, [sam]));
      final picker = _picker(2);
      await pumpPhotos(
        tester,
        world,
        picker: picker,
        ids: ['k1', 'n1', 'k2', 'n2'],
      );
      await openEventPhotos(tester, id);
      final store = storeOf(tester);
      final first = store.holds['finish n1'] = Completer<void>();
      final second = store.holds['finish n2'] = Completer<void>();

      await addFromPhone(tester);
      expect(picker.asked, [PhotoSource.library]);
      expect(picker.limitAsked, PhotoAmounts.pickedAtOnce);
      expect(find.byType(AppSheetPanel), findsNothing);

      // Two of this phone's, then the two already there.
      expect(tiles, findsNWidgets(4));
      expect(_mine, findsNWidgets(2));
      expect(_rings(tester), [
        EventPagesAmounts.ringUploading,
        EventPagesAmounts.ringUploading,
      ]);
      expect(_card(strings.photosEventAdding(2)), findsOneWidget);
      expect(_card(strings.photosEventAddingDone(0)), findsOneWidget);
      // Not photos yet: the line still counts what everyone sees.
      expect(onEvent(find.text('2 photos from Sam')), findsOneWidget);
      // Add waits until these are up.
      expect(addButton, findsNothing);

      // The first one lands: it is a photo now, in the same tile.
      final firstTile = tester.getRect(tiles.at(1));
      nowHas(world, id, [
        photoOf('n1', eventId: id, userId: alex.id),
        ...photosFrom(id, 2, [sam]),
      ]);
      first.complete();
      await tester.pumpAndSettle();
      expect(tiles, findsNWidgets(4));
      expect(_shown(tester), ['n1', 'p1', 'p2']);
      expect(
        tester.getRect(
          onEvent(
            find.byWidgetPredicate(
              (widget) => widget is EventPhotoTile && widget.photo.id == 'n1',
            ),
          ),
        ),
        firstTile,
      );
      expect(_card(strings.photosEventAdding(2)), findsOneWidget);
      expect(_card(strings.photosEventAddingDone(1)), findsOneWidget);
      expect(onEvent(find.text('3 photos from Sam and you')), findsOneWidget);

      // And the second: the card goes, and Add comes back.
      nowHas(world, id, [
        photoOf('n2', eventId: id, userId: alex.id),
        photoOf('n1', eventId: id, userId: alex.id),
        ...photosFrom(id, 2, [sam]),
      ]);
      second.complete();
      await tester.pumpAndSettle();
      expect(_shown(tester), ['n2', 'n1', 'p1', 'p2']);
      expect(onEvent(find.byType(EventPhotosStatus)), findsNothing);
      expect(onEvent(find.text('4 photos from Sam and you')), findsOneWidget);
      expect(addButton, findsOneWidget);
      expect(store.steps, containsAll(['finish n1', 'finish n2']));
    });

    testWidgets('the ring on a tile fills by the step its photo is on', (
      tester,
    ) async {
      final (world, id) = photosWorld(photos: (id) => photosFrom(id, 1, [sam]));
      await pumpPhotos(
        tester,
        world,
        picker: _picker(3),
        ids: ['k1', 'n1', 'k2', 'n2', 'k3', 'n3'],
      );
      await openEventPhotos(tester, id);
      final store = storeOf(tester);
      final hold = Completer<void>();
      for (final photo in ['n1', 'n2', 'n3']) {
        store.holds['start $photo'] = hold;
      }
      await addFromPhone(tester);
      // Two go at a time; the third waits its turn. Last picked first.
      expect(_rings(tester), [
        0,
        EventPagesAmounts.ringUploading,
        EventPagesAmounts.ringUploading,
      ]);
      hold.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('Take a photo opens the phone’s camera and adds the one '
        'taken', (tester) async {
      final (world, id) = photosWorld();
      final picker = FakePhotoPicker(photo: testPhotoBytes);
      await pumpPhotos(tester, world, picker: picker, ids: ['k1', 'n1']);
      await openEventPhotos(tester, id);
      storeOf(tester).holds['finish n1'] = Completer<void>();

      await tester.tap(pageButton(strings.photosEventAddPhotos));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.photosEventTake));
      await tester.pumpAndSettle();
      expect(picker.asked, [PhotoSource.camera]);
      expect(onEvent(find.byType(EventPhotosEmpty)), findsNothing);
      expect(tiles, findsOneWidget);
      expect(_card(strings.photosEventAdding(1)), findsOneWidget);

      nowHas(world, id, [photoOf('n1', eventId: id, userId: alex.id)]);
      storeOf(tester).holds['finish n1']!.complete();
      await tester.pumpAndSettle();
      expect(_shown(tester), ['n1']);
      expect(onEvent(find.text('1 photo from you')), findsOneWidget);
    });

    testWidgets('backing out of the picker or the camera adds nothing', (
      tester,
    ) async {
      final (world, id) = photosWorld(photos: (id) => photosFrom(id, 1, [sam]));
      final picker = FakePhotoPicker();
      await pumpPhotos(tester, world, picker: picker);
      await openEventPhotos(tester, id);

      await addFromPhone(tester);
      await tester.tap(addButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.photosEventTake));
      await tester.pumpAndSettle();
      expect(picker.asked, [PhotoSource.library, PhotoSource.camera]);
      expect(tiles, findsOneWidget);
      expect(onEvent(find.byType(EventPhotosStatus)), findsNothing);
      expect(storeOf(tester).steps, isEmpty);
    });

    testWidgets('the + in the folded bar adds too, and the page comes back '
        'to its top to show them', (tester) async {
      final (world, id) = photosWorld(
        photos: (id) => photosFrom(id, 30, [sam]),
      );
      await pumpPhotos(tester, world, picker: _picker(1), ids: ['k1', 'n1']);
      await openEventPhotos(tester, id);
      storeOf(tester).holds['finish n1'] = Completer<void>();
      await tester.drag(photosPage, const Offset(0, -600));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: onEvent(find.byType(EventPagesBar)),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is AppIconButton &&
                widget.semanticLabel == strings.photosEventAddPhotos,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.photosEventChoose));
      await tester.pumpAndSettle();
      expect(_mine, findsOneWidget);
      expect(_card(strings.photosEventAdding(1)), findsOneWidget);
      expect(pagesOf(tester).folded.value, isFalse);
      storeOf(tester).holds['finish n1']!.complete();
      await tester.pumpAndSettle();
    });
  });

  group('when photos don’t go', () {
    testWidgets('the failed ones keep their place, only this person sees '
        'them, and Try again sends them', (tester) async {
      final (world, id) = photosWorld(photos: (id) => photosFrom(id, 1, [sam]));
      await pumpPhotos(
        tester,
        world,
        picker: _picker(2),
        ids: ['k1', 'n1', 'k2', 'n2'],
      );
      await openEventPhotos(tester, id);
      final store = storeOf(tester);
      store.fails['start n1'] = [EventPhotoFailureKind.refused];
      store.fails['start n2'] = [EventPhotoFailureKind.refused];

      await addFromPhone(tester);
      expect(_card(strings.photosEventFailed(2)), findsOneWidget);
      expect(_card(strings.photosEventFailedNote(2)), findsOneWidget);
      expect(tiles, findsNWidgets(3));
      expect(_rings(tester), isEmpty);
      expect(onEvent(find.text('1 photo from Sam')), findsOneWidget);
      // More can be added meanwhile.
      expect(addButton, findsOneWidget);

      nowHas(world, id, [
        photoOf('n2', eventId: id, userId: alex.id),
        photoOf('n1', eventId: id, userId: alex.id),
        ...photosFrom(id, 1, [sam]),
      ]);
      await tester.tap(_cardButton(strings.photosEventTryAgain));
      await tester.pumpAndSettle();
      expect(onEvent(find.byType(EventPhotosStatus)), findsNothing);
      expect(_shown(tester), ['n2', 'n1', 'p1']);
    });

    testWidgets('a tap on one failed photo tries that one again', (
      tester,
    ) async {
      final (world, id) = photosWorld(photos: (id) => photosFrom(id, 1, [sam]));
      await pumpPhotos(
        tester,
        world,
        picker: _picker(2),
        ids: ['k1', 'n1', 'k2', 'n2'],
      );
      await openEventPhotos(tester, id);
      final store = storeOf(tester);
      store.fails['start n1'] = [EventPhotoFailureKind.refused];
      store.fails['start n2'] = [EventPhotoFailureKind.refused];
      await addFromPhone(tester);

      // The last picked is first: n2's tile.
      nowHas(world, id, [
        photoOf('n2', eventId: id, userId: alex.id),
        ...photosFrom(id, 1, [sam]),
      ]);
      await tester.tap(tiles.first);
      await tester.pumpAndSettle();
      expect(_card(strings.photosEventFailed(1)), findsOneWidget);
      expect(_card(strings.photosEventFailedNote(1)), findsOneWidget);
      expect(_shown(tester), ['n2', 'p1']);
      expect(tiles, findsNWidgets(3));
    });

    testWidgets('ones refused for good say why and can only be removed', (
      tester,
    ) async {
      final (world, id) = photosWorld(photos: (id) => photosFrom(id, 1, [sam]));
      await pumpPhotos(tester, world, picker: _picker(1), ids: ['k1', 'n1']);
      await openEventPhotos(tester, id);
      storeOf(tester).fails['start n1'] = [EventPhotoFailureKind.cancelled];

      await addFromPhone(tester);
      expect(_card(strings.photosEventCantAdd(1)), findsOneWidget);
      expect(_card(strings.photosEventCantAddCancelled), findsOneWidget);
      expect(_cardButton(strings.photosEventTryAgain), findsNothing);

      await tester.tap(_cardButton(strings.photosEventRemoveFailed));
      await tester.pumpAndSettle();
      expect(onEvent(find.byType(EventPhotosStatus)), findsNothing);
      expect(tiles, findsOneWidget);
    });

    testWidgets('offline they wait, the page says so, and they go when the '
        'phone is back', (tester) async {
      final (world, id) = photosWorld(photos: (id) => photosFrom(id, 1, [sam]));
      final online = FakeOnlineStatus(online: false);
      await pumpPhotos(
        tester,
        world,
        picker: _picker(2),
        online: online,
        ids: ['k1', 'n1', 'k2', 'n2'],
      );
      await openEventPhotos(tester, id);

      await addFromPhone(tester);
      expect(_card(strings.photosEventOfflineTitle), findsOneWidget);
      expect(_card(strings.photosEventOfflineNote(2)), findsOneWidget);
      expect(tiles, findsNWidgets(3));
      expect(_rings(tester), isEmpty, reason: 'a clock, not a ring');
      expect(storeOf(tester).steps, isEmpty);
      // More can be picked to wait with them.
      expect(addButton, findsOneWidget);

      nowHas(world, id, [
        photoOf('n2', eventId: id, userId: alex.id),
        photoOf('n1', eventId: id, userId: alex.id),
        ...photosFrom(id, 1, [sam]),
      ]);
      online.online = true;
      await tester.pumpAndSettle();
      expect(onEvent(find.byType(EventPhotosStatus)), findsNothing);
      expect(_shown(tester), ['n2', 'n1', 'p1']);
    });
  });

  group('where no more can be added', () {
    testWidgets('a full event says it holds 300, with no Add', (tester) async {
      final (world, id) = photosWorld(
        photos: (id) => photosFrom(id, EventPagesAmounts.eventHolds, [sam]),
      );
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);

      expect(_card(strings.photosEventFullTitle), findsOneWidget);
      expect(
        _card(strings.photosEventFullNote(EventPagesAmounts.eventHolds)),
        findsOneWidget,
      );
      expect(addButton, findsNothing);
    });

    testWidgets('a cancelled event keeps its photos and takes no more', (
      tester,
    ) async {
      final (world, id) = photosWorld(
        cancelled: true,
        photos: (id) => photosFrom(id, 2, [sam]),
      );
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      expect(_shown(tester), ['p1', 'p2']);
      expect(addButton, findsNothing);
      expect(onEvent(find.byType(EventPhotosStatus)), findsNothing);
    });

    testWidgets('after Rounds+ has ended the photos stay under the line '
        'that says so, with no Add', (tester) async {
      final (world, id) = photosWorld(
        pass: lapsedPlus,
        photos: (id) => photosFrom(id, 2, [sam]),
      );
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);

      final line = tester.widget<PhotosLapsedLine>(
        onEvent(find.byType(PhotosLapsedLine)),
      );
      expect(line.groupId, world.groupId);
      expect(line.endedAt, lapsedPlus.endedAt);
      expect(_shown(tester), ['p1', 'p2']);
      expect(addButton, findsNothing);
      expect(onEvent(find.byType(EventPhotosStatus)), findsNothing);
    });
  });

  // photos-2 Part B (V2CollageStart): beside Add, once the event is over.
  group('Collage', () {
    testWidgets('opens the collage over a past event’s photos, and Cancel '
        'comes back to them', (tester) async {
      final (world, id) = photosWorld(photos: (id) => photosFrom(id, 3, [sam]));
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      expect(
        tester.getRect(collageButton).right,
        lessThan(tester.getRect(addButton).left),
      );
      await tester.tap(collageButton);
      await tester.pumpAndSettle();
      expect(find.byType(CollageScreen).hitTestable(), findsOneWidget);
      await tester.tap(find.text(strings.topBarCancel));
      await tester.pumpAndSettle();
      expectOnPhotos(tester);
    });

    testWidgets('stays once the event is full of photos', (tester) async {
      final (world, id) = photosWorld(
        photos: (id) => photosFrom(id, 300, [sam]),
      );
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      expect(addButton, findsNothing);
      expect(collageButton, findsOneWidget);
    });

    for (final (where, make) in [
      (
        'on an event still to come',
        () => photosWorld(
          upcoming: true,
          photos: (id) => photosFrom(id, 3, [sam]),
        ),
      ),
      (
        'after Rounds+ has ended',
        () => photosWorld(
          pass: lapsedPlus,
          photos: (id) => photosFrom(id, 3, [sam]),
        ),
      ),
      (
        'on a cancelled event',
        () => photosWorld(
          cancelled: true,
          photos: (id) => photosFrom(id, 3, [sam]),
        ),
      ),
      ('with no photos', photosWorld),
    ]) {
      testWidgets('isn’t there $where', (tester) async {
        final (world, id) = make();
        await pumpPhotos(tester, world);
        await openEventPhotos(tester, id);
        expect(collageButton, findsNothing);
      });
    }
  });

  group('with Reduce Motion on', () {
    // Motion 55 · Save, menu and remove: "Reduce Motion: the photo fades
    // and the grid crossfades" (the close's review).
    testWidgets('when a photo is removed the others fade into their new '
        'places: nothing slides', (tester) async {
      reduceMotion(tester);
      final (world, id) = photosWorld(photos: (id) => photosFrom(id, 4, [sam]));
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      expect(_shown(tester), ['p1', 'p2', 'p3', 'p4']);
      final firstPlace = tester.getTopLeft(tiles.at(0));
      final secondPlace = tester.getTopLeft(tiles.at(1));

      nowHas(world, id, photosFrom(id, 4, [sam]).sublist(1));
      world.photos.heard(id);
      await _pumpUntilShown(tester, 3);
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(_shown(tester), ['p2', 'p3', 'p4']);
      // Each is already in its new place, part of the way to showing.
      expect(tester.getTopLeft(tiles.at(0)), firstPlace);
      expect(tester.getTopLeft(tiles.at(1)), secondPlace);
      expect(_showing(tester, 'p2'), inExclusiveRange(0, 1));
      expect(_showing(tester, 'p4'), inExclusiveRange(0, 1));

      await tester.pumpAndSettle();
      expect(_showing(tester, 'p2'), 1);
      expect(_showing(tester, 'p4'), 1);
      expect(tester.getTopLeft(tiles.at(0)), firstPlace);
    });

    testWidgets('a photo that keeps its place doesn’t fade', (tester) async {
      reduceMotion(tester);
      final (world, id) = photosWorld(photos: (id) => photosFrom(id, 4, [sam]));
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);

      nowHas(world, id, photosFrom(id, 4, [sam]).sublist(0, 3));
      world.photos.heard(id);
      await _pumpUntilShown(tester, 3);
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(_shown(tester), ['p1', 'p2', 'p3']);
      expect(_showing(tester, 'p1'), 1);
      expect(_showing(tester, 'p3'), 1);
      await tester.pumpAndSettle();
    });
  });
}
