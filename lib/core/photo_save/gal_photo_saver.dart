import 'dart:typed_data';

import 'package:gal/gal.dart';
import 'package:permission_handler/permission_handler.dart';

import 'photo_saver.dart';

/// Saves to the phone's photos with the `gal` package (Caleb's yes,
/// Dec 25, 2026).
///
/// The phone asks the first time, with its own prompt, and only to add: the
/// app never reads the library. A photo goes into the library itself, in
/// no album, so an Android phone on version 10 or later is never asked.
class GalPhotoSaver implements PhotoSaver {
  const GalPhotoSaver();

  static const _jpg = '.jpg';

  @override
  Future<PhotoSaveOutcome> save(Uint8List jpeg, {required String name}) async {
    try {
      if (!await Gal.requestPermission()) return PhotoSaveOutcome.notAllowed;
      await Gal.putImageBytes(jpeg, name: _bare(name));
      return PhotoSaveOutcome.saved;
    } on GalException catch (error) {
      if (error.type == GalExceptionType.permissionDenied) {
        return PhotoSaveOutcome.notAllowed;
      }
      throw PhotoSaveFailure(error);
    } on Exception catch (error) {
      throw PhotoSaveFailure(error);
    }
  }

  @override
  Future<void> openSettings() async {
    await openAppSettings();
  }

  /// The package wants the name without its ending, and reads the kind of
  /// picture from the picture itself.
  String _bare(String name) => name.toLowerCase().endsWith(_jpg)
      ? name.substring(0, name.length - _jpg.length)
      : name;
}
