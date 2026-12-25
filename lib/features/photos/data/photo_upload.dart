import 'package:flutter/foundation.dart';

import 'event_photo_failure.dart';

/// Where a photo picked on this phone is on its way to its event.
enum PhotoUploadStep {
  /// Waiting its turn, or for the phone to be back online.
  waiting,

  /// Being made smaller on the phone.
  shrinking,

  /// On its way to the server.
  uploading,

  /// It didn't go. It stays until it is tried again or given up.
  failed,
}

/// One photo on its way to an event.
@immutable
class PhotoUpload {
  const PhotoUpload({
    required this.key,
    required this.eventId,
    this.step = PhotoUploadStep.waiting,
    this.failure,
    this.preview,
  });

  /// Names this upload on this phone, for `retry` and `giveUp`. Not the
  /// photo's id on the server: that is in [PhotoLanded].
  final String key;

  final String eventId;
  final PhotoUploadStep step;

  /// Why it failed; null unless [step] is `failed`.
  final EventPhotoFailureKind? failure;

  /// The small copy, once it is made, to show while the photo uploads.
  final Uint8List? preview;

  PhotoUpload at(
    PhotoUploadStep step, {
    EventPhotoFailureKind? failure,
    Uint8List? preview,
  }) => PhotoUpload(
    key: key,
    eventId: eventId,
    step: step,
    failure: failure,
    preview: preview ?? this.preview,
  );
}

/// A photo from this phone that everyone can now see, under [photoId].
typedef PhotoLanded = ({String key, String eventId, String photoId});

/// Reads a picked photo's bytes. Called when its turn comes, so twenty
/// photos picked together aren't all in memory at once.
typedef ReadPhoto = Future<Uint8List> Function();
