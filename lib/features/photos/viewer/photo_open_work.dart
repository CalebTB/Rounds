import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/photo_save/photo_save_providers.dart';
import '../../../core/photo_save/photo_saver.dart';
import '../../../core/share/share_providers.dart';
import '../cover/event_covers.dart';
import '../data/event_photo.dart';
import '../data/event_photo_failure.dart';
import '../data/event_photo_providers.dart';
import '../data/photo_reads.dart';

/// How saving the open photo to the phone went.
enum PhotoSaved {
  /// It is in the phone's photos.
  saved,

  /// The phone doesn't let the app add to its photos (V2PhotoSaveOff).
  notAllowed,

  /// It couldn't be fetched, or the phone wouldn't keep it.
  failed,
}

/// How removing or reporting the open photo went, or making it the cover.
enum PhotoTaken {
  /// Done: it is gone, for everyone or for this person.
  done,

  /// It was already gone: someone else removed it first.
  gone,

  /// It didn't go through, and the photo is as it was.
  failed,
}

/// The name a photo is saved and shared under, from [words] ("Photo from
/// Bonfire night"): the words without what a file's name can't hold, and
/// the ending every photo here has.
String photoFileName(String words) {
  final plain = words
      .replaceAll(_notInNames, ' ')
      .replaceAll(_spaces, ' ')
      .trim();
  return '$plain$_ending';
}

final _notInNames = RegExp(r'[\\/:*?"<>|\x00-\x1F]');
final _spaces = RegExp(r'\s+');
const _ending = '.jpg';

/// Fetches [photo]'s file and adds it to the phone's photos as [name].
Future<PhotoSaved> savePhoto(
  WidgetRef ref,
  EventPhoto photo, {
  required String name,
}) async {
  try {
    final jpeg = await ref.read(eventPhotosRepositoryProvider).file(photo.path);
    final outcome = await ref.read(photoSaverProvider).save(jpeg, name: name);
    return switch (outcome) {
      PhotoSaveOutcome.saved => PhotoSaved.saved,
      PhotoSaveOutcome.notAllowed => PhotoSaved.notAllowed,
    };
  } on EventPhotoFailure {
    return PhotoSaved.failed;
  } on PhotoSaveFailure {
    return PhotoSaved.failed;
  }
}

/// Fetches [photo]'s file and hands it to the phone's share sheet as
/// [name], opening from [origin] where the phone wants one. False when it
/// couldn't. Closing the share sheet without sharing is not a failure.
Future<bool> sharePhoto(
  WidgetRef ref,
  EventPhoto photo, {
  required String name,
  Rect? origin,
}) async {
  try {
    final jpeg = await ref.read(eventPhotosRepositoryProvider).file(photo.path);
    await ref
        .read(shareSheetProvider)
        .sharePhoto(jpeg, name: name, origin: origin);
    return true;
  } on Exception {
    return false;
  }
}

/// Removes [photo] for everyone.
Future<PhotoTaken> removePhoto(WidgetRef ref, EventPhoto photo) =>
    _take(() => ref.read(eventPhotoStoreProvider).remove(photo.id));

/// Reports [photo], which hides it for this person.
Future<PhotoTaken> reportPhoto(WidgetRef ref, EventPhoto photo) =>
    _take(() => ref.read(eventPhotoStoreProvider).report(photo.id));

/// Makes [photo] its event's cover, or with [off] stops using it as one.
Future<PhotoTaken> setPhotoAsCover(
  WidgetRef ref,
  EventPhoto photo, {
  bool off = false,
}) => _take(
  () => ref
      .read(eventCoversProvider.notifier)
      .choose(photo.eventId, off ? null : photo.id),
);

Future<PhotoTaken> _take(Future<void> Function() work) async {
  try {
    await work();
    return PhotoTaken.done;
  } on EventPhotoFailure catch (failure) {
    return failure.kind == EventPhotoFailureKind.notFound
        ? PhotoTaken.gone
        : PhotoTaken.failed;
  }
}

/// Reads an event's photos again, its group's album and the covers, once
/// one has been removed or reported: a cover goes with its photo.
void refreshPhotos(WidgetRef ref, String eventId, {String? groupId}) {
  ref
    ..invalidate(eventPhotosProvider(eventId))
    ..invalidate(eventCoversProvider);
  if (groupId != null) ref.invalidate(photoAlbumProvider(groupId));
}
