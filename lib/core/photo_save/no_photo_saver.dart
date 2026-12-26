import 'dart:typed_data';

import 'package:permission_handler/permission_handler.dart';

import 'photo_saver.dart';

/// The stand-in until the package that saves to the phone's photos is in
/// `pubspec.yaml` (photos-1, Part A's note: it waits on Caleb's yes).
/// Every save fails, so the screen says it couldn't save and nothing is
/// claimed that didn't happen. Settings opens as it will then.
class NoPhotoSaver implements PhotoSaver {
  const NoPhotoSaver();

  @override
  Future<PhotoSaveOutcome> save(Uint8List jpeg, {required String name}) async =>
      throw const PhotoSaveFailure('no package to save with yet');

  @override
  Future<void> openSettings() async {
    await openAppSettings();
  }
}
