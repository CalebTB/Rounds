import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import '../data/event_photo_failure.dart';
import '../data/photo_upload.dart';
import '../data/photo_uploads.dart';

/// A photo from this phone that went up while its event was being looked
/// at: the upload it was, and its small copy, so its tile keeps its place
/// and its picture as it turns into a photo everyone sees (Motion 54).
@immutable
class LandedPhoto {
  const LandedPhoto({required this.key, this.preview});

  /// The upload's key (`PhotoUpload.key`).
  final String key;
  final Uint8List? preview;
}

/// What this phone is adding to one event, for its Photos page and the
/// switch's ring.
@immutable
class EventPhotoAdding {
  const EventPhotoAdding({
    this.uploads = const [],
    this.total = 0,
    this.done = 0,
    this.landed = const {},
  });

  /// The event's photos still in the queue, in the order they were added.
  final List<PhotoUpload> uploads;

  /// How many photos are in the lot being added now, and how many of them
  /// are up ("Adding 8 photos", "5 done"). Both 0 once none is on its way.
  final int total;
  final int done;

  /// This phone's photos that went up, by their id on the server, oldest
  /// first.
  final Map<String, LandedPhoto> landed;

  /// Those on their way: waiting, being made smaller or uploading.
  Iterable<PhotoUpload> get going =>
      uploads.where((upload) => upload.step != PhotoUploadStep.failed);

  Iterable<PhotoUpload> get failed =>
      uploads.where((upload) => upload.step == PhotoUploadStep.failed);

  /// How much of the lot is up, from 0 to 1, or null with none on its way.
  double? get share => going.isEmpty || total == 0 ? null : done / total;
}

/// Whether trying a failed photo again could work. The others were
/// refused for good: the event is full, cancelled or gone, the group's
/// Rounds+ ended, or the phone can't read the photo.
bool canTryAgain(EventPhotoFailureKind? failure) => switch (failure) {
  EventPhotoFailureKind.offline ||
  EventPhotoFailureKind.tooMany ||
  EventPhotoFailureKind.placeLost ||
  EventPhotoFailureKind.refused ||
  null => true,
  EventPhotoFailureKind.needsPlus ||
  EventPhotoFailureKind.full ||
  EventPhotoFailureKind.cancelled ||
  EventPhotoFailureKind.notFound ||
  EventPhotoFailureKind.notYours ||
  EventPhotoFailureKind.unreadable => false,
};

/// What this phone is adding to an event, by the event's id: its part of
/// the app's upload queue (`photoUploadsProvider`), counted as one lot
/// while any of it is on its way, and the photos that went up.
///
/// It stays while the event has photos in the queue, so the count is
/// still right when the person leaves the event and comes back, and lets
/// go when they sign out, as the queue does.
final eventPhotoAddingProvider = NotifierProvider.autoDispose
    .family<EventPhotoAddingController, EventPhotoAdding, String>(
      EventPhotoAddingController.new,
    );

class EventPhotoAddingController extends Notifier<EventPhotoAdding> {
  EventPhotoAddingController(this.eventId);

  final String eventId;

  /// The uploads counted in the lot being added.
  final _lot = <String>{};
  int _done = 0;
  var _landed = <String, LandedPhoto>{};

  /// Lets the provider go once the event has nothing in the queue.
  void Function()? _letGo;

  PhotoUploads get _queue => ref.read(photoUploadsProvider.notifier);

  @override
  EventPhotoAdding build() {
    // Someone else's photos are never shown: start again.
    ref.watch(currentPersonProvider.select((person) => person?.id));
    _lot.clear();
    _done = 0;
    _landed = {};
    _letGo?.call();
    _letGo = null;
    final landed = _queue.landed.listen(_onLanded);
    ref
      ..onDispose(landed.cancel)
      ..listen(photoUploadsProvider, (_, queue) => state = _read(queue));
    return _read(ref.read(photoUploadsProvider));
  }

  /// Tries every failed photo that could still go.
  void tryAgain() {
    for (final upload in state.failed.toList()) {
      if (canTryAgain(upload.failure)) _queue.retry(upload.key);
    }
  }

  /// Tries one failed photo again, or takes it away when it can't go.
  void tryOrRemove(String key) {
    for (final upload in state.failed) {
      if (upload.key != key) continue;
      return canTryAgain(upload.failure)
          ? _queue.retry(key)
          : _queue.giveUp(key);
    }
  }

  /// Takes away the failed photos that can't go.
  void removeRefused() {
    for (final upload in state.failed.toList()) {
      if (!canTryAgain(upload.failure)) _queue.giveUp(upload.key);
    }
  }

  void _onLanded(PhotoLanded photo) {
    if (photo.eventId != eventId) return;
    Uint8List? preview;
    for (final upload in ref.read(photoUploadsProvider)) {
      if (upload.key == photo.key) preview = upload.preview;
    }
    _landed = {
      ..._landed,
      photo.photoId: LandedPhoto(key: photo.key, preview: preview),
    };
    if (_lot.contains(photo.key)) _done++;
  }

  EventPhotoAdding _read(List<PhotoUpload> queue) {
    final mine = [
      for (final upload in queue)
        if (upload.eventId == eventId) upload,
    ];
    final going = [
      for (final upload in mine)
        if (upload.step != PhotoUploadStep.failed) upload.key,
    ];
    if (going.isEmpty) {
      _lot.clear();
      _done = 0;
    } else {
      _lot.addAll(going);
    }
    if (mine.isEmpty) {
      _letGo?.call();
      _letGo = null;
    } else {
      _letGo ??= ref.keepAlive().close;
    }
    return EventPhotoAdding(
      uploads: mine,
      total: _lot.length,
      done: _done,
      landed: _landed,
    );
  }
}
