// Saving a photo to the phone before the package that does it is in
// (photos-1, Part C): the stand-in says it couldn't, so Save tells the
// person rather than pretend.
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/photo_save/no_photo_saver.dart';
import 'package:rounds/core/photo_save/photo_save_providers.dart';
import 'package:rounds/core/photo_save/photo_saver.dart';

void main() {
  test('the stand-in never says a photo was saved', () async {
    await expectLater(
      const NoPhotoSaver().save(Uint8List(3), name: 'Photo.jpg'),
      throwsA(isA<PhotoSaveFailure>()),
    );
  });

  test('is what Save uses until the real one is in', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(photoSaverProvider), isA<NoPhotoSaver>());
  });
}
