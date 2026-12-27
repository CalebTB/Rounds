import 'package:flutter/foundation.dart';

import '../data/event_photo.dart';
import '../data/photo_upload.dart';
import 'event_photo_adding.dart';

/// One tile of an event's Photos page: a photo everyone sees, or one from
/// this phone on its way there.
@immutable
class EventPhotoEntry {
  const EventPhotoEntry({
    required this.key,
    this.photo,
    this.upload,
    this.preview,
    this.fromThisPhone = false,
  });

  /// Names the tile for as long as it shows. A photo from this phone keeps
  /// its upload's, so one tile sees it all the way up.
  final String key;

  /// The photo, once everyone can see it and it has been read.
  final EventPhoto? photo;

  /// Where it is in the queue, while it is there.
  final PhotoUpload? upload;

  /// Its small copy from this phone, once it is made.
  final Uint8List? preview;

  /// Whether it went up from this phone while the page was open.
  final bool fromThisPhone;
}

/// The tiles of an event's Photos page, first to last: this phone's
/// photos still in the queue, the last one added first, then those just
/// up and not read back yet, then the event's [photos], newest first.
///
/// So a photo keeps its place as it goes up: the next to land is the one
/// nearest the photos already there, and it becomes the newest of them.
/// [held] are photos left out for now (`EventPhotosPage`).
List<EventPhotoEntry> eventPhotoEntries({
  required EventPhotoAdding adding,
  required List<EventPhoto> photos,
  Set<String> held = const {},
}) {
  final read = {for (final photo in photos) photo.id};
  return [
    for (final upload in adding.uploads.reversed)
      EventPhotoEntry(
        key: 'u:${upload.key}',
        upload: upload,
        preview: upload.preview,
        fromThisPhone: true,
      ),
    for (final MapEntry(key: id, value: landed)
        in adding.landed.entries.toList().reversed)
      if (!read.contains(id))
        EventPhotoEntry(
          key: 'u:${landed.key}',
          preview: landed.preview,
          fromThisPhone: true,
        ),
    for (final photo in photos)
      if (adding.landed[photo.id] case final landed?)
        EventPhotoEntry(
          key: 'u:${landed.key}',
          photo: photo,
          preview: landed.preview,
          fromThisPhone: true,
        )
      else if (!held.contains(photo.id))
        EventPhotoEntry(key: 'p:${photo.id}', photo: photo),
  ];
}
