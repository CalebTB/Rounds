import 'dart:typed_data';

/// Puts photos on an event and takes them off. Adding goes in the three steps the server takes them in
/// (the `event_photos` migration's header): keep a place, upload the
/// photo's two files, say both are up. Each step can be sent again and
/// changes nothing the second time.
///
/// The screens' queue, `PhotoUploads`, runs the steps. Every failure is an
/// `EventPhotoFailure`.
abstract interface class EventPhotoStore {
  /// Keeps a place on the event for the photo [photoId], an id the phone
  /// made, [width] by [height] pixels. Only the person adding it sees it
  /// until [finish]. With [forCover] it is then the event's cover, which
  /// only the host adds, with or without Rounds+.
  Future<void> start({
    required String eventId,
    required String photoId,
    required int width,
    required int height,
    required bool forCover,
  });

  /// Uploads one of the photo's two files: the photo, or with [small] its
  /// small copy for grids. A file already there counts as uploaded.
  Future<void> upload({
    required String eventId,
    required String photoId,
    required bool small,
    required Uint8List jpeg,
  });

  /// Shows the photo to everyone who sees the event's photos. Both files
  /// have to be up.
  Future<void> finish(String photoId);

  /// Takes the photo and its files away for everyone.
  Future<void> remove(String photoId);

  /// Makes the photo [photoId] the event's cover, in place of the one it
  /// has, or takes the cover off with null: the host alone. With Rounds+
  /// the photo that was the cover stays among the event's photos; without
  /// it a cover is the only picture an event holds, so it is deleted.
  Future<void> setCover({required String eventId, required String? photoId});

  /// Reports a friend's photo to the Rounds team. It is hidden for the
  /// caller from then on, and whoever added it isn't told. Reporting it
  /// again changes nothing.
  Future<void> report(String photoId);
}

/// The name of a photo's file in Storage, as the server's
/// `event_photo_path` writes it: the photo, or with [small] its small copy
/// for grids.
String eventPhotoPath({
  required String eventId,
  required String photoId,
  required bool small,
}) => '$eventId/$photoId${small ? '.small' : ''}.jpg';
