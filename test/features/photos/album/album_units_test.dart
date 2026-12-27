// The album's sums: its years, how many tiles an event gets, the photos on
// the Crew card, and its wording (photos-1 Part D).
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/photos/album/album_tiles.dart';
import 'package:rounds/features/photos/album/album_words.dart';
import 'package:rounds/features/photos/album/album_years.dart';
import 'package:rounds/features/photos/data/photo_album.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_event_photos.dart';
import '../../../support/fake_time_zone.dart';
import 'album_test_kit.dart';

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  group('years', () {
    test('events fall under their year, newest year first, in the order '
        'the album gives them', () {
      final years = albumYears(boardAlbum, zone);
      expect([for (final year in years) year.year], [2027, 2026]);
      expect(
        [for (final event in years.first.events) event.eventId],
        ['cabin'],
      );
      expect(
        [for (final event in years.last.events) event.eventId],
        ['nye', 'friendsgiving', 'bonfire'],
      );
    });

    test('an event at a time is filed by this phone’s day', () {
      // 11:30 PM on Dec 31 in Central is already Jan 1 in UTC.
      final late = AlbumEvent(
        eventId: 'late',
        title: 'Countdown',
        start: StartsAt(
          zone.momentAt(
            const CalendarDay(2026, 12, 31),
            const ClockTime(23, 30),
          ),
        ),
        photoCount: 1,
        newest: [photoOf('a', eventId: 'late')],
      );
      expect(albumYearOf(late, zone), 2026);
      expect(albumYearOf(late, const FakeTimeZone(Duration.zero)), 2027);
    });

    test('an event with no day yet is filed by its newest photo', () {
      // photoOf adds its photos on Oct 18, 2026.
      final undated = albumEvent('poll', 'Game night', null, 2);
      expect(albumYearOf(undated, zone), 2026);
      final years = albumYears(
        PhotoAlbum([boardAlbum.events.first, undated]),
        zone,
      );
      expect([for (final year in years) year.year], [2027, 2026]);
    });

    test('a year is one run, even when the album’s order strays', () {
      final album = PhotoAlbum([
        albumEvent('a', 'A', const CalendarDay(2026, 12, 31), 1),
        albumEvent('b', 'B', const CalendarDay(2027, 1, 1), 1),
        albumEvent('c', 'C', const CalendarDay(2026, 12, 30), 1),
      ]);
      final years = albumYears(album, zone);
      expect([for (final year in years) year.year], [2027, 2026]);
      expect(
        [for (final event in years.last.events) event.eventId],
        ['a', 'c'],
      );
    });

    test('an empty album has no years', () {
      expect(albumYears(const PhotoAlbum([]), zone), isEmpty);
    });
  });

  group('tiles', () {
    test('one row, and a second from $albumSecondRowFrom photos', () {
      AlbumEvent of(int count) =>
          albumEvent('e', 'E', const CalendarDay(2026, 10, 17), count);
      expect(albumTilesOf(of(1)), 1);
      expect(albumTilesOf(of(2)), 2);
      expect(albumTilesOf(of(3)), 3);
      expect(albumTilesOf(of(12)), 3);
      expect(albumTilesOf(of(24)), 3);
      expect(albumTilesOf(of(albumSecondRowFrom - 1)), 3);
      expect(albumTilesOf(of(albumSecondRowFrom)), 6);
      expect(albumTilesOf(of(31)), 6);
    });

    test('never more tiles than photos sent', () {
      final thin = AlbumEvent(
        eventId: 'thin',
        title: 'Thin',
        start: null,
        photoCount: 40,
        newest: [photoOf('a'), photoOf('b')],
      );
      expect(albumTilesOf(thin), 2);
    });

    test('the Crew card takes each event’s newest photo first', () {
      expect(
        [for (final photo in albumCardPhotosOf(boardAlbum)) photo.id],
        ['cabin-0', 'nye-0', 'friendsgiving-0', 'bonfire-0'],
      );
      final two = PhotoAlbum(boardAlbum.events.take(2).toList());
      expect(
        [for (final photo in albumCardPhotosOf(two)) photo.id],
        ['cabin-0', 'nye-0', 'cabin-1', 'nye-1'],
      );
      final few = PhotoAlbum([
        albumEvent('solo', 'Solo', const CalendarDay(2026, 10, 17), 2),
      ]);
      expect(
        [for (final photo in albumCardPhotosOf(few)) photo.id],
        ['solo-0', 'solo-1'],
      );
      expect(albumCardPhotosOf(const PhotoAlbum([])), isEmpty);
    });
  });

  group('words', () {
    test('the line under the title', () {
      expect(
        strings.albumSubtitle(groupName: 'The Usuals', album: boardAlbum),
        'The Usuals · 85 photos from 4 events',
      );
      expect(
        strings.albumSubtitle(
          groupName: 'The Usuals',
          album: const PhotoAlbum([]),
        ),
        'The Usuals',
      );
      expect(strings.albumSubtitle(groupName: 'The Usuals'), 'The Usuals');
      expect(strings.albumSubtitle(groupName: null), isNull);
      expect(
        strings.albumSubtitle(groupName: null, album: boardAlbum),
        '85 photos from 4 events',
      );
    });

    test('one photo from one event', () {
      final one = PhotoAlbum([
        albumEvent('solo', 'Solo', const CalendarDay(2026, 10, 17), 1),
      ]);
      expect(strings.albumCounts(one), '1 photo from 1 event');
      expect(
        strings.albumCounts(const PhotoAlbum([])),
        strings.photosAlbumNone,
      );
    });

    test('the line under an event’s name', () {
      expect(
        strings.albumEventLine(boardAlbum.events.first, zone),
        'Sat, Jan 16 · 12 photos',
      );
      expect(
        strings.albumEventLine(albumEvent('poll', 'Game night', null, 1), zone),
        '1 photo',
      );
    });
  });
}
