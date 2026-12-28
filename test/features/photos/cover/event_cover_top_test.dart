// The cover at the top of an event (V2EventCoverUpcoming,
// V2EventCoverToday, V2EventCover, V2EventCoverScrolled, V2FreePastCover,
// V2CoverUploading, V2CoverFailed), before, during and after it.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/refresh/refresh_mark.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_skeleton.dart';
import 'package:rounds/features/photos/cover/cover_bar.dart';
import 'package:rounds/features/photos/cover/cover_mark.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/event/event_pages_bar.dart';
import 'package:rounds/features/photos/event/event_photo_entry_tile.dart';

import '../../../support/app_harness.dart';
import 'cover_test_kit.dart';

/// Scrolls the event by [by] and lets it settle.
Future<void> _scroll(WidgetTester tester, double by) async {
  await tester.drag(onEvent(find.byType(Scrollable)).first, Offset(0, -by));
  await tester.pumpAndSettle();
}

/// The photos marked "Cover" on the Photos page.
List<String> _marked(WidgetTester tester) => [
  for (final tile in tester.widgetList<EventPhotoEntryTile>(
    onEvent(find.byType(EventPhotoEntryTile)),
  ))
    if (tile.marksCover)
      for (final mark in tester.widgetList<CoverMark>(
        find.descendant(
          of: find.byWidget(tile),
          matching: find.byType(CoverMark),
        ),
      ))
        if (tester
                .widget<KeptOpacity>(
                  find.descendant(
                    of: find.byWidget(mark),
                    matching: find.byType(KeptOpacity),
                  ),
                )
                .opacity ==
            1)
          mark.photo.id,
];

void main() {
  group('Where it shows', () {
    for (final (words, world) in [
      ('before the event', coverWorld(upcoming: true)),
      ('once it is over', coverWorld()),
      ('in a free group', freeCoverWorld()),
      ('to a guest', coverWorld(upcoming: true, me: alex)),
      ('on a cancelled event', coverWorld(upcoming: true, cancelled: true)),
      ('once Rounds+ has ended', coverWorld(upcoming: true, pass: lapsedPlus)),
    ]) {
      testWidgets('edge to edge under the status bar $words', (tester) async {
        await pumpPhotos(tester, world.$1);
        await openEvent(tester, world.$2);
        expectCovered(tester);
      });
    }

    testWidgets('on both pages of the event', (tester) async {
      final (world, id) = coverWorld();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      final details = tester.getRect(coverTop);
      await tester.tap(switchHalf('Photos · 3'));
      await tester.pumpAndSettle();
      expectOnPhotos(tester);
      expect(tester.getRect(coverTop), details);
    });

    testWidgets('a free group\'s past event with a cover is one page: no '
        'switch, and nothing of Rounds+ (Caleb, Dec 27)', (tester) async {
      final (world, id) = freeCoverWorld(upcoming: false);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      expectCovered(tester);
      expect(pageSwitch, findsNothing);
      expect(find.textContaining('Rounds+'), findsNothing);
      expect(find.text('Photos'), findsNothing);
    });

    testWidgets('a cover that can\'t be read leaves the event plain', (
      tester,
    ) async {
      final (world, id) = coverWorld(upcoming: true);
      world.photos.failure = EventPhotoFailureKind.offline;
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      expect(tester.takeException(), isNull);
      expectPlain(tester);
      expect(onEvent(find.text('Bonfire night')), findsWidgets);
    });

    testWidgets('the loading page has its room (V2 skeleton)', (tester) async {
      final (world, id) = coverWorld(upcoming: true);
      await pumpPhotos(tester, world);
      world.events.eventHold = Completer<void>();
      await openEvent(tester, id, settle: false);
      await tester.pump(const Duration(milliseconds: 400));
      expect(onEvent(find.byType(EventSkeleton)), findsOneWidget);
      expect(
        tester.widget<EventSkeleton>(onEvent(find.byType(EventSkeleton))).cover,
        isNotNull,
      );
      world.events.eventHold!.complete();
      world.events.eventHold = null;
      await tester.pumpAndSettle();
      expectCovered(tester);
    });

    testWidgets('it is one picture to a screen reader, and the bar over it '
        'reads Back and More', (tester) async {
      final handle = tester.ensureSemantics();
      final (world, id) = coverWorld(upcoming: true);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      expect(
        tester.getSemantics(find.bySemanticsLabel(strings.eventCoverTitle)),
        isSemantics(isImage: true),
      );
      expect(
        find.bySemanticsLabel(strings.topBarBack(strings.tabEvents)),
        findsOneWidget,
      );
      expect(more, findsOneWidget);
      handle.dispose();
    });
  });

  group('Scrolling', () {
    testWidgets('it scrolls away, and the plain bar takes its ground once it '
        'has gone by (V2EventCoverScrolled)', (tester) async {
      final (world, id) = coverWorld(upcoming: true);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      final moreAt = tester.getCenter(more);
      await _scroll(tester, 400);
      final bar = onEvent(find.byType(EventPagesBar));
      expect(bar, findsOneWidget);
      expect(find.byType(CoverBar), findsNothing);
      expect(
        tester.getRect(coverTop).bottom,
        lessThanOrEqualTo(tester.getRect(bar).bottom),
      );
      // More stays put under the finger as the bars change.
      expect(tester.getCenter(more), moreAt);

      await _scroll(tester, -900);
      expectCovered(tester);
    });

    testWidgets('pulled down, it refreshes under the status bar', (
      tester,
    ) async {
      final (world, id) = coverWorld(upcoming: true);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      final pull = await tester.startGesture(tester.getCenter(coverTop));
      for (var i = 0; i < 20; i++) {
        await pull.moveBy(const Offset(0, 20));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await pull.up();
      await frames(tester, AppDurations.durationFast);
      final mark = find.byType(RefreshMark);
      expect(mark, findsOneWidget);
      expect(
        tester.getTopLeft(mark).dy,
        greaterThanOrEqualTo(
          MediaQuery.viewPaddingOf(tester.element(coverTop)).top,
        ),
      );
      await tester.pumpAndSettle();
      expectCovered(tester);
    });
  });

  group('Coming and going', () {
    testWidgets('a cover set on another phone opens, and one removed there '
        'folds away', (tester) async {
      final (world, id) = coverWorld(upcoming: true, me: alex, cover: null);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      expectPlain(tester);

      world.photos
        ..cover(id, 'p1')
        ..heard(id);
      await frames(tester, AppDurations.durationBase * 0.5);
      expect(coverOpen(tester), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expectCovered(tester);

      world.photos
        ..cover(id, null)
        ..heard(id);
      await tester.pumpAndSettle();
      expectPlain(tester);
    });

    testWidgets('removing the cover photo clears the cover, everywhere it '
        'shows', (tester) async {
      final (world, id) = coverWorld(upcoming: true);
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      expectCovered(tester);
      await tester.tap(tiles.at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(strings.photoOpenMore));
      await tester.pumpAndSettle();
      expect(find.text(strings.eventCoverGoesToo), findsOneWidget);
      await tester.tap(find.text(strings.photoOpenRemove));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(AppButton).hitTestable().first);
      await tester.pumpAndSettle();
      expect(storeOf(tester).steps, ['remove p2']);
      expectPlain(tester);
      expect(switchHalf('Photos · 2'), findsOneWidget);
    });

    testWidgets('with Reduce Motion on its room is there at once and it '
        'fades in', (tester) async {
      reduceMotion(tester);
      final (world, id) = coverWorld(upcoming: true, me: alex, cover: null);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      world.photos
        ..cover(id, 'p1')
        ..heard(id);
      await tester.pumpAndSettle();
      expectCovered(tester);
    });
  });

  group('On its way up from this phone', () {
    Future<(EventWorld, String)> pick(
      WidgetTester tester, {
      List<EventPhotoFailureKind> fails = const [],
      Completer<void>? hold,
      String? cover,
    }) async {
      final (world, id) = coverWorld(
        upcoming: true,
        count: cover == null ? 0 : 3,
        cover: cover,
      );
      await pumpPhotos(
        tester,
        world,
        picker: FakePhotoPicker(photo: testPhotoBytes),
        ids: ['k1', 'n1'],
      );
      await openEvent(tester, id);
      final store = storeOf(tester);
      store.fails['start n1 as cover'] = [...fails];
      if (hold != null) store.holds['finish n1'] = hold;
      await tester.tap(more);
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.eventCoverTitle));
      await frames(tester, const Duration(milliseconds: 900));
      return (world, id);
    }

    testWidgets('it shows at once with a ring, on this phone only '
        '(V2CoverUploading)', (tester) async {
      final hold = Completer<void>();
      final (world, id) = await pick(tester, hold: hold);
      expectCovered(tester);
      expect(
        find.bySemanticsLabel(strings.eventCoverUploading),
        findsOneWidget,
      );
      expect(layersIn(tester, coverTop).single, isA<MemoryImage>());
      expect(world.photos.byEvent[id], isEmpty);

      hold.complete();
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(strings.eventCoverUploading), findsNothing);
      expectCovered(tester);
      // The picture it had stays under the server's, so it never blinks.
      expect(layersIn(tester, coverTop).first, isA<MemoryImage>());
    });

    testWidgets('one that failed says so over the picture, and Try again '
        'sends it (V2CoverFailed)', (tester) async {
      final (world, id) = await pick(
        tester,
        fails: [EventPhotoFailureKind.refused],
      );
      await tester.pumpAndSettle();
      expectCovered(tester);
      expect(find.text(strings.eventCoverUploadFailed), findsOneWidget);
      expect(find.text(strings.eventCoverUploadFailedNote), findsOneWidget);

      await tester.tap(find.text(strings.eventCoverTryAgain));
      await tester.pumpAndSettle();
      expect(find.text(strings.eventCoverUploadFailed), findsNothing);
      expect(world.photos.byEvent[id]!.single.isCover, isTrue);
      expectCovered(tester);
    });
  });

  group('"Cover" on its photo, on the Photos page', () {
    testWidgets('before the event is over, on the cover alone, and read '
        '(V2EventCoverUpcomingPhotos)', (tester) async {
      final (world, id) = coverWorld(upcoming: true);
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      expect(_marked(tester), ['p2']);
      expect(
        find.bySemanticsLabel(RegExp(RegExp.escape(strings.eventCoverIs))),
        findsOneWidget,
      );
      world.photos
        ..cover(id, 'p1')
        ..heard(id);
      await tester.pumpAndSettle();
      expect(_marked(tester), ['p1']);
    });

    testWidgets('not once it is over (V2EventCoverPhotos)', (tester) async {
      final (world, id) = coverWorld();
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      expect(find.byType(CoverMark), findsNothing);
    });
  });
}
