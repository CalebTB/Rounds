import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

import 'event_photo_failure.dart';
import 'photo_shrinker.dart';

/// Opens the photo with the phone's own decoder, which turns it the right
/// way up and makes it smaller as it opens it, so a large photo is never
/// held at full size. Then writes the two JPEGs away from the screen's
/// thread, so nothing stutters.
///
/// The JPEGs are written from the picture alone, so whatever the original
/// carried beside it, such as where it was taken, stays on the phone.
class PhonePhotoShrinker implements PhotoShrinker {
  const PhonePhotoShrinker();

  @override
  Future<ShrunkPhoto> shrink(Uint8List original) async {
    try {
      final opened = await _open(original);
      try {
        final pixels = (await opened.toByteData())!;
        return await _writeAway(pixels, opened.width, opened.height);
      } finally {
        opened.dispose();
      }
    } on Object {
      // The decoder throws whatever it likes for a file it can't open.
      throw const EventPhotoFailure(EventPhotoFailureKind.unreadable);
    }
  }

  static Future<ui.Image> _open(Uint8List original) async {
    final codec = await ui.instantiateImageCodecWithSize(
      await ui.ImmutableBuffer.fromUint8List(original),
      getTargetSize: (width, height) {
        final size = fitInside(width, height, photoLongSide);
        return ui.TargetImageSize(width: size.width, height: size.height);
      },
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  /// Static, so the other isolate is handed the pixels and nothing else.
  static Future<ShrunkPhoto> _writeAway(
    ByteData pixels,
    int width,
    int height,
  ) => Isolate.run(() => writeJpegs(pixels, width, height));
}

/// [width] by [height] made to fit a square of [longSide], keeping its
/// shape: never larger than it was, and never thinner than one pixel.
({int width, int height}) fitInside(int width, int height, int longSide) {
  final longer = max(width, height);
  if (longer <= longSide) return (width: width, height: height);
  int fit(int side) => max(1, (side * longSide / longer).round());
  return (width: fit(width), height: fit(height));
}

/// Writes the photo and its small copy from [pixels], the picture as the
/// phone's decoder gives it: four bytes a pixel, red, green, blue and how
/// solid it is, the colours already dimmed by the last. See-through parts
/// come out white, as JPEG has none.
ShrunkPhoto writeJpegs(ByteData pixels, int width, int height) {
  final rgba = pixels.buffer.asUint8List(
    pixels.offsetInBytes,
    pixels.lengthInBytes,
  );
  final rgb = Uint8List(width * height * 3);
  for (var from = 0, to = 0; to < rgb.length; from += 4, to += 3) {
    final white = 255 - rgba[from + 3];
    rgb[to] = rgba[from] + white;
    rgb[to + 1] = rgba[from + 1] + white;
    rgb[to + 2] = rgba[from + 2] + white;
  }
  final photo = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: rgb.buffer,
  );
  final size = fitInside(width, height, smallPhotoLongSide);
  final small = size == (width: width, height: height)
      ? photo
      : img.copyResize(
          photo,
          width: size.width,
          height: size.height,
          interpolation: img.Interpolation.average,
        );
  Uint8List jpeg(img.Image image, int quality) =>
      img.encodeJpg(image, quality: quality, chroma: img.JpegChroma.yuv420);
  return ShrunkPhoto(
    photo: jpeg(photo, photoQuality),
    small: jpeg(small, smallPhotoQuality),
    width: width,
    height: height,
  );
}
