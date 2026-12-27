import 'package:flutter/foundation.dart';

import '../../events/event_start.dart';
import 'event_photo.dart';

/// A group's album: every event the person can open that has photos, newest
/// event first.
@immutable
class PhotoAlbum {
  const PhotoAlbum(this.events);

  final List<AlbumEvent> events;

  /// How many photos it holds, over all its events.
  int get photoCount =>
      events.fold(0, (count, event) => count + event.photoCount);
}

/// One event in the album.
@immutable
class AlbumEvent {
  const AlbumEvent({
    required this.eventId,
    required this.title,
    required this.start,
    required this.photoCount,
    required this.newest,
  });

  final String eventId;
  final String title;

  /// Null while its day is still being picked.
  final EventStart? start;

  /// How many photos it has, [newest] included.
  final int photoCount;

  /// Its newest photos, at most [albumPhotosPerEvent], in the order its
  /// Photos page shows them. Never empty.
  final List<EventPhoto> newest;
}

/// The most photos the album reads for each event: two rows of tiles
/// (`photo_album`, which sends no more).
const albumPhotosPerEvent = 6;
