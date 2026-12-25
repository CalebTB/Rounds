// Making a photo ready on the phone (photos-1 Part A): its sizes, the right
// way up, and nothing in the file but the picture.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rounds/features/event_photos/event_photo_failure.dart';
import 'package:rounds/features/event_photos/phone_photo_shrinker.dart';
import 'package:rounds/features/event_photos/photo_shrinker.dart';

const _shrinker = PhonePhotoShrinker();

/// A picture red on its left half and blue on its right.
img.Image halves(int width, int height) {
  final picture = img.Image(width: width, height: height);
  for (final pixel in picture) {
    if (pixel.x < width ~/ 2) {
      pixel.setRgb(255, 0, 0);
    } else {
      pixel.setRgb(0, 0, 255);
    }
  }
  return picture;
}

img.Image open(Uint8List jpeg) => img.decodeJpg(jpeg)!;

Matcher isAbout(int red, int green, int blue) => isA<img.Pixel>()
    .having((pixel) => pixel.r, 'red', closeTo(red, 12))
    .having((pixel) => pixel.g, 'green', closeTo(green, 12))
    .having((pixel) => pixel.b, 'blue', closeTo(blue, 12));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a large photo fits 2048 pixels and its small copy 480, in its own '
      'shape', () async {
    final shrunk = await _shrinker.shrink(img.encodeJpg(halves(4032, 3024)));
    expect((shrunk.width, shrunk.height), (2048, 1536));
    final photo = open(shrunk.photo);
    expect((photo.width, photo.height), (2048, 1536));
    final small = open(shrunk.small);
    expect((small.width, small.height), (480, 360));
    expect(small.getPixel(20, 180), isAbout(255, 0, 0));
    expect(small.getPixel(460, 180), isAbout(0, 0, 255));
  });

  test('a photo already small enough keeps its size', () async {
    final shrunk = await _shrinker.shrink(img.encodeJpg(halves(300, 200)));
    expect((shrunk.width, shrunk.height), (300, 200));
    final small = open(shrunk.small);
    expect((small.width, small.height), (300, 200));
  });

  test('a photo the phone held on its side comes out the right way up, and '
      'where it was taken stays on the phone', () async {
    final sideways = halves(3000, 2000);
    sideways.exif.imageIfd
      ..orientation = 6
      ..make = 'Some phone';
    sideways.exif.gpsIfd.setGpsLocation(latitude: 41.88, longitude: -87.63);
    final original = img.encodeJpg(sideways);
    expect(latin1.decode(original), contains('Exif'));
    expect(img.decodeJpgExif(original)!.gpsIfd.isEmpty, isFalse);

    final shrunk = await _shrinker.shrink(original);
    // Turned a quarter clockwise: the left half is on top.
    expect((shrunk.width, shrunk.height), (1365, 2048));
    final photo = open(shrunk.photo);
    expect((photo.width, photo.height), (1365, 2048));
    expect(photo.getPixel(680, 100), isAbout(255, 0, 0));
    expect(photo.getPixel(680, 1950), isAbout(0, 0, 255));
    for (final file in [shrunk.photo, shrunk.small]) {
      expect(latin1.decode(file), isNot(contains('Exif')));
      expect(latin1.decode(file), isNot(contains('Some phone')));
    }
  });

  test('see-through parts of a picture come out white', () async {
    final picture = img.Image(width: 64, height: 64, numChannels: 4);
    img.fillRect(
      picture,
      x1: 0,
      y1: 0,
      x2: 31,
      y2: 63,
      color: img.ColorRgba8(0, 128, 0, 255),
    );
    final shrunk = await _shrinker.shrink(img.encodePng(picture));
    expect(open(shrunk.photo).getPixel(8, 32), isAbout(0, 128, 0));
    expect(open(shrunk.photo).getPixel(56, 32), isAbout(255, 255, 255));
  });

  test('a file that isn\'t a photo is unreadable', () async {
    for (final bytes in [Uint8List(0), utf8.encode('not a photo')]) {
      await expectLater(
        _shrinker.shrink(bytes),
        throwsA(
          isA<EventPhotoFailure>().having(
            (failure) => failure.kind,
            'kind',
            EventPhotoFailureKind.unreadable,
          ),
        ),
      );
    }
  });

  test('a long thin picture keeps at least a pixel of its width', () {
    expect(fitInside(10000, 2, 2048), (width: 2048, height: 1));
    expect(fitInside(2048, 2048, photoLongSide), (width: 2048, height: 2048));
  });
}
