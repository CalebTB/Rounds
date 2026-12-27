import 'dart:typed_data';

/// How saving a photo to the phone ended, when it didn't fail.
enum PhotoSaveOutcome {
  /// It is in the phone's photos.
  saved,

  /// The person hasn't let the app add to their photos: they said no when
  /// the phone asked, or turned it off in Settings since (V2PhotoSaveOff).
  notAllowed,
}

/// Saving a photo that didn't work for any other reason, such as no room
/// left on the phone.
class PhotoSaveFailure implements Exception {
  const PhotoSaveFailure([this.cause]);

  /// What the phone said, for the log. Never shown.
  final Object? cause;

  @override
  String toString() => 'PhotoSaveFailure($cause)';
}

/// Saves a photo to the phone's own photos (photos-1, Builds 4; Decided 0:
/// anyone who can see a photo can save it).
///
/// Features save through this and never through the package, so a test
/// puts a fake in its place. The phone asks once, the first time, with its
/// own prompt (V2PhotoSaveAsk); the app only ever adds, and never reads the
/// library.
abstract interface class PhotoSaver {
  /// Adds [jpeg] to the phone's photos under [name], a file name ending in
  /// `.jpg`. Fails with a [PhotoSaveFailure].
  Future<PhotoSaveOutcome> save(Uint8List jpeg, {required String name});

  /// Opens the phone's Settings on the app's own page, where adding to
  /// photos is turned back on.
  Future<void> openSettings();
}
