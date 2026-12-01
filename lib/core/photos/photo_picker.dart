import 'dart:typed_data';

/// Where a photo comes from: the phone's camera or its photo library.
enum PhotoSource { camera, library }

/// The phone's own camera and photo picker. Only this knows the plugin, so
/// screens and tests never touch it.
abstract interface class PhotoPicker {
  /// A photo taken or chosen from [source], as JPEG bytes no wider or
  /// taller than [maxSide] points, or null when the person backed out or
  /// the phone refused access.
  Future<Uint8List?> pick(PhotoSource source, {required int maxSide});
}
