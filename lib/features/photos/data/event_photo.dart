import 'package:flutter/foundation.dart';

import 'event_photo_store.dart';

/// A photo on an event, as everyone who sees the event's photos sees it.
/// One still on its way from this phone is a `PhotoUpload` instead.
@immutable
class EventPhoto {
  const EventPhoto({
    required this.id,
    required this.eventId,
    required this.userId,
    required this.width,
    required this.height,
    required this.addedAt,
    this.isCover = false,
  });

  /// From a row of `event_photos`, or a photo in `photo_album`'s answer,
  /// which leaves its event to [eventId].
  factory EventPhoto.fromRow(Map<String, dynamic> row, {String? eventId}) =>
      EventPhoto(
        id: row['id'] as String,
        eventId: eventId ?? row['event_id'] as String,
        userId: row['user_id'] as String,
        width: (row['width'] as num).toInt(),
        height: (row['height'] as num).toInt(),
        addedAt: DateTime.parse(row['uploaded_at'] as String),
        isCover: row['is_cover'] as bool,
      );

  final String id;
  final String eventId;

  /// Who added it. They may have left the group since.
  final String userId;

  /// The photo's size in pixels, to lay it out before it loads.
  final int width;
  final int height;

  /// When everyone could see it, not when it was taken: that never leaves
  /// the phone it was taken on.
  final DateTime addedAt;

  /// Whether it is the event's cover (`photos-2`).
  final bool isCover;

  /// The photo's file, for the open photo, saving and sharing.
  String get path =>
      eventPhotoPath(eventId: eventId, photoId: id, small: false);

  /// Its small copy's, for tiles.
  String get smallPath =>
      eventPhotoPath(eventId: eventId, photoId: id, small: true);

  @override
  bool operator ==(Object other) =>
      other is EventPhoto &&
      other.id == id &&
      other.eventId == eventId &&
      other.userId == userId &&
      other.width == width &&
      other.height == height &&
      other.addedAt == addedAt &&
      other.isCover == isCover;

  @override
  int get hashCode =>
      Object.hash(id, eventId, userId, width, height, addedAt, isCover);
}
