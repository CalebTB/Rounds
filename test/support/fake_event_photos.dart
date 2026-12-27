import 'dart:async';
import 'dart:typed_data';

import 'package:rounds/features/photos/data/event_photo.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/data/event_photos_repository.dart';
import 'package:rounds/features/photos/data/photo_album.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';

/// Events' photos in memory (photos-1). Seed [byEvent], newest first, and
/// [albums] by group. Every group has Rounds+ unless [passes] says
/// otherwise for it, or [everyGroup] for all the rest. A file's link names
/// its path, and one in [gone] has none.
///
/// [failure] makes every call fail with it; while [hold] is set every call
/// waits on it first. [heard] fires a live change.
class FakeEventPhotos implements EventPhotosRepository {
  FakeEventPhotos({
    this.byEvent = const {},
    this.albums = const {},
    this.passes = const {},
    this.everyGroup = const PhotosPass(PhotosPassState.on),
  });

  /// Groups that never had Rounds+, as the shots of screens built before
  /// photos have them: an event has no Photos page and Group settings no
  /// Album row, unless [passes] gives a group its own.
  FakeEventPhotos.free({
    this.byEvent = const {},
    this.albums = const {},
    this.passes = const {},
  }) : everyGroup = const PhotosPass(PhotosPassState.never);

  Map<String, List<EventPhoto>> byEvent;
  Map<String, PhotoAlbum> albums;
  Map<String, PhotosPass> passes;

  /// What a group [passes] doesn't name has.
  final PhotosPass everyGroup;
  final gone = <String>{};

  EventPhotoFailureKind? failure;
  Completer<void>? hold;

  /// Each request for links, with the paths in it.
  final linksAsked = <List<String>>[];

  final _changes = StreamController<String?>.broadcast();

  /// As a photo on [eventId] changing does, or any with null.
  void heard(String? eventId) => _changes.add(eventId);

  /// Makes [photoId] the cover of [eventId], or takes the cover off with
  /// null. With [add] the photo is a new one, Sam's.
  void cover(String eventId, String? photoId, {bool add = false}) => byEvent = {
    ...byEvent,
    eventId: [
      if (add) photoOf(photoId!, eventId: eventId, isCover: true),
      for (final photo in byEvent[eventId] ?? const <EventPhoto>[])
        EventPhoto(
          id: photo.id,
          eventId: photo.eventId,
          userId: photo.userId,
          width: photo.width,
          height: photo.height,
          addedAt: photo.addedAt,
          isCover: photo.id == photoId,
        ),
    ],
  };

  /// Takes the photo [photoId] away, and the cover with it when it is one.
  void drop(String photoId) => byEvent = {
    for (final MapEntry(key: eventId, value: photos) in byEvent.entries)
      eventId: [
        for (final photo in photos)
          if (photo.id != photoId) photo,
      ],
  };

  Future<void> _ready() async {
    await hold?.future;
    final kind = failure;
    if (kind != null) throw EventPhotoFailure(kind);
  }

  @override
  Future<List<EventPhoto>> photos(String eventId) async {
    await _ready();
    return byEvent[eventId] ?? const [];
  }

  @override
  Future<Map<String, String>> covers() async {
    await _ready();
    return {
      for (final MapEntry(key: eventId, value: photos) in byEvent.entries)
        for (final photo in photos)
          if (photo.isCover) eventId: photo.id,
    };
  }

  @override
  Future<PhotoAlbum> album(String groupId) async {
    await _ready();
    return albums[groupId] ?? const PhotoAlbum([]);
  }

  @override
  Future<PhotosPass> pass(String groupId) async {
    await _ready();
    return passes[groupId] ?? everyGroup;
  }

  @override
  Future<Map<String, Uri>> links(List<String> paths) async {
    linksAsked.add(paths);
    await _ready();
    return {
      for (final path in paths)
        if (!gone.contains(path)) path: Uri.parse('https://photos.test/$path'),
    };
  }

  @override
  Future<Uint8List> file(String path) async {
    await _ready();
    return Uint8List.fromList(path.codeUnits);
  }

  @override
  Stream<String?> changes() => _changes.stream;
}

/// A photo for a test: [id] on [eventId], added [minutesAgo] before noon on
/// Oct 18, 2026.
EventPhoto photoOf(
  String id, {
  String eventId = 'bonfire',
  String userId = 'sam',
  int minutesAgo = 0,
  bool isCover = false,
}) => EventPhoto(
  id: id,
  eventId: eventId,
  userId: userId,
  width: 2048,
  height: 1536,
  addedAt: DateTime.utc(
    2026,
    10,
    18,
    12,
  ).subtract(Duration(minutes: minutesAgo)),
  isCover: isCover,
);
