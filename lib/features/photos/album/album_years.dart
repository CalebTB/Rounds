import 'package:flutter/foundation.dart';

import '../../../core/clock/phone_time_zone.dart';
import '../data/photo_album.dart';

/// One year of the album: the events that fall in it, newest first, under
/// the year's heading (V2Album).
@immutable
class AlbumYear {
  const AlbumYear(this.year, this.events);

  final int year;

  /// Never empty.
  final List<AlbumEvent> events;
}

/// The year [event] is filed under on this phone's calendar: its day's, or,
/// while its day is still being picked, its newest photo's.
int albumYearOf(AlbumEvent event, PhoneTimeZone zone) =>
    (event.start?.dayIn(zone) ?? zone.dayOf(event.newest.first.addedAt)).year;

/// [album]'s events by year, newest year first, each year's events in the
/// order the album gives them.
///
/// The album comes newest event first already. An event near midnight on
/// New Year's Eve can fall in another year on this phone than where its
/// moment sorts, so the years are sorted here, and each year is one run.
List<AlbumYear> albumYears(PhotoAlbum album, PhoneTimeZone zone) {
  final byYear = <int, List<AlbumEvent>>{};
  for (final event in album.events) {
    byYear.putIfAbsent(albumYearOf(event, zone), () => []).add(event);
  }
  final years = byYear.keys.toList()..sort((a, b) => b.compareTo(a));
  return [for (final year in years) AlbumYear(year, byYear[year]!)];
}
