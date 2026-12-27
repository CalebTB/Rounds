import 'dart:async';
import 'dart:typed_data';

import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/data/event_photo_store.dart';
import 'package:rounds/features/photos/data/photo_shrinker.dart';

import 'fake_event_photos.dart';

/// An [EventPhotoStore] that writes down each step it is asked for in
/// [steps], such as `start a` or `upload a small`, with a photo's id as the
/// test's id maker gave it.
///
/// A step in [fails] fails once with each kind listed for it, in order. A
/// step in [holds] waits for its completer first.
///
/// With [photos] a photo that is removed, and a cover that is set, taken
/// off or up, shows in what they have, as on the server.
class FakeEventPhotoStore implements EventPhotoStore {
  FakeEventPhotoStore([this.photos]);

  final FakeEventPhotos? photos;
  final _covers = <String, String>{};

  final steps = <String>[];
  final fails = <String, List<EventPhotoFailureKind>>{};
  final holds = <String, Completer<void>>{};

  @override
  Future<void> start({
    required String eventId,
    required String photoId,
    required int width,
    required int height,
    required bool forCover,
  }) async {
    await _step('start $photoId${forCover ? ' as cover' : ''}');
    if (forCover) _covers[photoId] = eventId;
  }

  @override
  Future<void> upload({
    required String eventId,
    required String photoId,
    required bool small,
    required Uint8List jpeg,
  }) => _step('upload $photoId ${small ? 'small' : 'photo'}');

  @override
  Future<void> finish(String photoId) async {
    await _step('finish $photoId');
    final eventId = _covers.remove(photoId);
    if (eventId != null) photos?.cover(eventId, photoId, add: true);
  }

  @override
  Future<void> remove(String photoId) async {
    await _step('remove $photoId');
    photos?.drop(photoId);
  }

  @override
  Future<void> setCover({
    required String eventId,
    required String? photoId,
  }) async {
    await _step('cover $eventId ${photoId ?? 'off'}');
    photos?.cover(eventId, photoId);
  }

  @override
  Future<void> report(String photoId) => _step('report $photoId');

  Future<void> _step(String step) async {
    steps.add(step);
    await holds[step]?.future;
    final failures = fails[step];
    if (failures != null && failures.isNotEmpty) {
      throw EventPhotoFailure(failures.removeAt(0));
    }
  }
}

/// A [PhotoShrinker] that hands back a tiny photo, and counts its work in
/// [shrunk]. Bytes that are empty can't be opened.
class FakePhotoShrinker implements PhotoShrinker {
  int shrunk = 0;

  @override
  Future<ShrunkPhoto> shrink(Uint8List original) async {
    if (original.isEmpty) {
      throw const EventPhotoFailure(EventPhotoFailureKind.unreadable);
    }
    shrunk++;
    return ShrunkPhoto(
      photo: original,
      small: Uint8List.sublistView(original, 0, 1),
      width: 4,
      height: 3,
    );
  }
}
