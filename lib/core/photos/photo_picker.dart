import 'dart:typed_data';

/// Where a photo comes from: the phone's camera or its photo library.
enum PhotoSource { camera, library }

/// Reads a picked photo's bytes. Called when its turn comes, so twenty
/// photos picked together aren't all in memory at once.
typedef ReadPhoto = Future<Uint8List> Function();

/// The phone's own camera and photo picker. Only this knows the plugin, so
/// screens and tests never touch it.
abstract interface class PhotoPicker {
  /// A photo taken or chosen from [source], as JPEG bytes no wider or
  /// taller than [maxSide] points, or null when the person backed out or
  /// the phone refused access.
  Future<Uint8List?> pick(PhotoSource source, {required int maxSide});

  /// Up to [limit] photos (two or more) chosen together from the phone's
  /// library, in the order they were chosen, just as the phone has them.
  /// Empty when the person backed out.
  Future<List<ReadPhoto>> pickSeveral({required int limit});

  /// A photo taken with the camera now, just as the phone took it, or null
  /// when the person backed out or the phone refused access.
  Future<ReadPhoto?> take();
}
