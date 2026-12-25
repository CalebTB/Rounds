import 'dart:typed_data';

/// How long the longer side of an uploaded photo is, in pixels, and how
/// hard it is pressed: sharp full screen on any phone, and well under a
/// megabyte (photos-1, Builds 1).
const photoLongSide = 2048;
const photoQuality = 85;

/// The same for the small copy that grids show.
const smallPhotoLongSide = 480;
const smallPhotoQuality = 75;

/// A photo made ready to upload: the photo and its small copy, both JPEG
/// and the right way up, with nothing in them but the picture (no place,
/// no time, no phone).
class ShrunkPhoto {
  const ShrunkPhoto({
    required this.photo,
    required this.small,
    required this.width,
    required this.height,
  });

  final Uint8List photo;
  final Uint8List small;

  /// [photo]'s size in pixels.
  final int width;
  final int height;
}

/// Makes photos smaller on the phone before they are uploaded.
abstract interface class PhotoShrinker {
  /// [original], in any format the phone can open, made ready to upload. A
  /// photo already small enough keeps its size. Throws an
  /// `EventPhotoFailure` (`unreadable`) when the phone can't open it.
  Future<ShrunkPhoto> shrink(Uint8List original);
}
