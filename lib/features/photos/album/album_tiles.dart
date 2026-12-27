import 'dart:math' as math;

import '../../../core/theme/theme.dart';
import '../data/event_photo.dart';
import '../data/photo_album.dart';

/// How many photos an event needs before the album gives it a second row
/// (V2Album: New Year's Eve, with 31, has two rows; Bonfire night, with
/// 24, has one). The boards draw no rule; this one fits them.
const albumSecondRowFrom = 30;

/// How many photos the album's card on Crew shows, in one row
/// (V2AlbumCrew, `grid(…, 4)`).
const albumCardPhotos = 4;

/// How many of [event]'s photos the album shows as tiles: one row, or two
/// for an event with [albumSecondRowFrom] photos or more, and never more
/// than the album was sent.
int albumTilesOf(AlbumEvent event) => math.min(
  event.newest.length,
  event.photoCount >= albumSecondRowFrom
      ? albumPhotosPerEvent
      : PhotoAmounts.columns,
);

/// The photos on the album's card on Crew: the newest photo of each event,
/// newest event first, then each event's next, until there are
/// [albumCardPhotos]. So the row shows more than one night when the album
/// has more than one (V2AlbumCrew).
List<EventPhoto> albumCardPhotosOf(PhotoAlbum album) {
  final picked = <EventPhoto>[];
  for (var place = 0; place < albumPhotosPerEvent; place++) {
    for (final event in album.events) {
      if (place >= event.newest.length) continue;
      picked.add(event.newest[place]);
      if (picked.length == albumCardPhotos) return picked;
    }
  }
  return picked;
}
