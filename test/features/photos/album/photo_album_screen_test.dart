// The group album's screen in each of its states (photos-1 Part D:
// V2Album, V2AlbumEmpty, V2AlbumLoading, V2AlbumLapsed).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/events/past_events_view.dart';
import 'package:rounds/features/photos/album/album_empty.dart';
import 'package:rounds/features/photos/album/album_event_section.dart';
import 'package:rounds/features/photos/album/album_skeleton.dart';
import 'package:rounds/features/photos/album/album_year_chips.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/data/photo_album.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';
import 'package:rounds/features/photos/locked/photos_lapsed_line.dart';
import 'package:rounds/features/photos/shared/event_photo_tile.dart';
import 'package:rounds/features/photos/shared/photo_tile_veil.dart';

import '../../../support/app_harness.dart';
import 'album_test_kit.dart';

Finder _tilesOf(String title) => find.descendant(
  of: sectionOf(title),
  matching: find.byType(EventPhotoTile),
);

void main() {
  testWidgets('the album lists every event with photos, newest first, under '
      'its year', (tester) async {
    final album = AlbumWorld(album: boardAlbum);
    await album.pump(tester);
    await album.open(tester);

    expect(onAlbum(find.text(strings.photosAlbumTitle)), findsOneWidget);
    expect(
      onAlbum(find.text('The Usuals · 85 photos from 4 events')),
      findsOneWidget,
    );
    expect(onAlbum(find.text('Sat, Jan 16 · 12 photos')), findsOneWidget);
    expect(onAlbum(find.text('Thu, Dec 31 · 31 photos')), findsOneWidget);

    // Newest event first, each year's heading over its events: at every
    // place in the list, what is built is a run of the album's own order,
    // top to bottom, and between them the places show every event.
    final list = onAlbum(find.byType(CustomScrollView));
    final order = [for (final event in boardAlbum.events) event.eventId];
    final seen = <String>{};
    var betweenYears = false;
    final year2026 = onAlbum(
      find.byWidgetPredicate(
        (widget) => widget is AlbumYearHeading && widget.year == 2026,
      ),
    );
    double topOf(Finder finder) => tester.getTopLeft(finder).dy;
    void check() {
      final built =
          tester
              .widgetList<AlbumEventSection>(
                onAlbum(find.byType(AlbumEventSection)),
              )
              .toList()
            ..sort(
              (a, b) =>
                  topOf(find.byWidget(a)).compareTo(topOf(find.byWidget(b))),
            );
      final ids = [for (final section in built) section.event.eventId];
      expect(ids, isNotEmpty);
      final from = order.indexOf(ids.first);
      expect(ids, order.sublist(from, from + ids.length));
      seen.addAll(ids);
      // 2026's heading sits between the two years' events.
      final nye = sectionOf('New Year’s Eve');
      if (year2026.evaluate().isEmpty || nye.evaluate().isEmpty) return;
      expect(topOf(year2026), lessThan(topOf(nye)));
      final cabin = sectionOf('Snow cabin');
      if (cabin.evaluate().isEmpty) return;
      expect(topOf(cabin), lessThan(topOf(year2026)));
      betweenYears = true;
    }

    check();
    final headings = onAlbum(find.byType(AlbumYearHeading));
    expect(tester.widget<AlbumYearHeading>(headings.first).year, 2027);
    expect(topOf(headings.first), lessThan(topOf(sectionOf('Snow cabin'))));
    expect(
      topOf(sectionOf('Snow cabin')),
      lessThan(topOf(sectionOf('New Year’s Eve'))),
    );
    for (var step = 0; step < 6; step++) {
      await tester.drag(list, const Offset(0, -300));
      await tester.pumpAndSettle();
      check();
    }
    expect(seen, order.toSet());
    expect(betweenYears, isTrue);
  });

  testWidgets('an event shows one row of its newest photos, two from 30, '
      'and counts the rest on the last tile', (tester) async {
    final album = AlbumWorld(
      album: PhotoAlbum([
        albumEvent(
          'nye',
          'New Year’s Eve',
          const CalendarDay(2026, 12, 31),
          31,
        ),
        albumEvent('cabin', 'Snow cabin', const CalendarDay(2026, 12, 12), 12),
        albumEvent('walk', 'Dog walk', const CalendarDay(2026, 12, 5), 2),
      ]),
    );
    await album.pump(tester);
    await album.open(tester);

    expect(_tilesOf('New Year’s Eve'), findsNWidgets(6));
    expect(
      find.descendant(
        of: sectionOf('New Year’s Eve'),
        matching: find.text('+25'),
      ),
      findsOneWidget,
    );
    expect(_tilesOf('Snow cabin'), findsNWidgets(3));
    expect(
      find.descendant(of: sectionOf('Snow cabin'), matching: find.text('+9')),
      findsOneWidget,
    );
    // Nothing left to count: no "+".
    expect(_tilesOf('Dog walk'), findsNWidgets(2));
    expect(
      find.descendant(
        of: sectionOf('Dog walk'),
        matching: find.byType(PhotoTileMore),
      ),
      findsNothing,
    );
    // One year: nothing to jump to.
    expect(find.byType(AlbumYearChips), findsNothing);
    expect(
      tester.getSemantics(_tilesOf('Snow cabin').last).label,
      contains('9 more photos from Snow cabin'),
    );
  });

  testWidgets('the first load shows the skeleton, with the title over it', (
    tester,
  ) async {
    final album = AlbumWorld(album: boardAlbum);
    await album.pump(tester);
    album.photos.hold = Completer<void>();
    await album.open(tester, settle: false);
    await tester.pump(const Duration(seconds: 1));

    expect(onAlbum(find.byType(AlbumSkeleton)), findsOneWidget);
    expect(onAlbum(find.text(strings.photosAlbumTitle)), findsOneWidget);
    expect(onAlbum(find.byType(AlbumEventSection)), findsNothing);

    album.photos.hold!.complete();
    album.photos.hold = null;
    await tester.pumpAndSettle();
    expect(onAlbum(find.byType(AlbumSkeleton)), findsNothing);
    expect(sectionOf('Snow cabin'), findsOneWidget);
  });

  testWidgets('a failed load says so, and Try again reads it again', (
    tester,
  ) async {
    final album = AlbumWorld(album: boardAlbum);
    await album.pump(tester);
    album.photos.failure = EventPhotoFailureKind.values.first;
    await album.open(tester);

    expect(
      onAlbum(find.text(strings.photosAlbumLoadFailedTitle)),
      findsOneWidget,
    );
    expect(
      onAlbum(find.text(strings.photosAlbumLoadFailedMessage)),
      findsOneWidget,
    );

    album.photos.failure = null;
    await tester.tap(onAlbum(find.byType(AppButton)).first);
    await tester.pumpAndSettle();
    expect(find.text(strings.photosAlbumLoadFailedTitle), findsNothing);
    expect(sectionOf('Snow cabin'), findsOneWidget);
  });

  group('with no photos yet', () {
    testWidgets('it says what lands here, and Pick a past event opens '
        'Events on Past', (tester) async {
      final album = AlbumWorld();
      await album.pump(tester);
      await album.open(tester);

      expect(onAlbum(find.byType(AlbumEmpty)), findsOneWidget);
      expect(onAlbum(find.text('The Usuals')), findsOneWidget);
      expect(onAlbum(find.text(strings.photosAlbumEmptyTitle)), findsOneWidget);
      expect(
        onAlbum(find.text(strings.photosAlbumEmptyMessage)),
        findsOneWidget,
      );

      await tester.tap(
        onAlbum(
          find.widgetWithText(AppButton, strings.photosAlbumEmptyAction),
        ).first,
      );
      await tester.pumpAndSettle();
      expect(find.byType(EventsScreen).hitTestable(), findsOneWidget);
      expect(find.byType(PastEventsView), findsOneWidget);
    });

    testWidgets('there is no button once Rounds+ has ended', (tester) async {
      final album = AlbumWorld(pass: lapsed);
      await album.pump(tester);
      await album.open(tester);

      expect(onAlbum(find.byType(AlbumEmpty)), findsOneWidget);
      expect(
        find.widgetWithText(AppButton, strings.photosAlbumEmptyAction),
        findsNothing,
      );
      expect(onAlbum(find.byType(PhotosLapsedLine)), findsOneWidget);
    });
  });

  testWidgets('once Rounds+ has ended its line sits between the title and '
      'the years', (tester) async {
    final album = AlbumWorld(album: boardAlbum, pass: lapsed);
    await album.pump(tester);
    await album.open(tester);

    final line = onAlbum(find.byType(PhotosLapsedLine));
    expect(line, findsOneWidget);
    expect(tester.widget<PhotosLapsedLine>(line).endedAt, lapsed.endedAt);
    expect(
      tester.getTopLeft(line).dy,
      greaterThan(
        tester.getBottomLeft(onAlbum(find.text(strings.photosAlbumTitle))).dy,
      ),
    );
    expect(
      tester.getBottomLeft(line).dy,
      lessThanOrEqualTo(
        tester.getTopLeft(onAlbum(find.byType(AlbumYearChips))).dy,
      ),
    );
  });

  testWidgets('with Rounds+ on there is no such line', (tester) async {
    final album = AlbumWorld(
      album: boardAlbum,
      pass: const PhotosPass(PhotosPassState.on),
    );
    await album.pump(tester);
    await album.open(tester);
    expect(find.byType(PhotosLapsedLine), findsNothing);
  });

  testWidgets('a friend’s new photo lands while the album shows', (
    tester,
  ) async {
    final album = AlbumWorld(album: boardAlbum);
    await album.pump(tester);
    await album.open(tester);
    expect(sectionOf('Game night'), findsNothing);

    album.photos.albums = {
      album.groupId: PhotoAlbum([
        albumEvent('games', 'Game night', const CalendarDay(2027, 2, 6), 1),
        ...boardAlbum.events,
      ]),
    };
    album.photos.heard('games');
    await tester.pumpAndSettle();

    expect(sectionOf('Game night'), findsOneWidget);
    expect(
      onAlbum(find.text('The Usuals · 86 photos from 5 events')),
      findsOneWidget,
    );
  });

  testWidgets('a pull down reads the album again', (tester) async {
    final album = AlbumWorld(album: boardAlbum);
    await album.pump(tester);
    await album.open(tester);

    album.photos.albums = {
      album.groupId: PhotoAlbum(boardAlbum.events.take(1).toList()),
    };
    await tester.drag(
      onAlbum(find.byType(CustomScrollView)),
      const Offset(0, 400),
    );
    await tester.pumpAndSettle();

    expect(
      onAlbum(find.text('The Usuals · 12 photos from 1 event')),
      findsOneWidget,
    );
    expect(sectionOf('Bonfire night'), findsNothing);
  });
}
