import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import 'photo_picker.dart';

/// [PhotoPicker] on `image_picker`: the phone's own camera and photo
/// library. A refused permission reads as backing out.
class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// JPEG quality for a picked photo: small enough to load fast in a tile,
  /// with no visible loss at a tile's size.
  static const _jpegQuality = 85;

  @override
  Future<Uint8List?> pick(PhotoSource source, {required int maxSide}) async {
    try {
      final file = await _picker.pickImage(
        source: switch (source) {
          PhotoSource.camera => ImageSource.camera,
          PhotoSource.library => ImageSource.gallery,
        },
        maxWidth: maxSide.toDouble(),
        maxHeight: maxSide.toDouble(),
        imageQuality: _jpegQuality,
        requestFullMetadata: false,
      );
      return file == null ? null : await file.readAsBytes();
    } on Exception {
      return null;
    }
  }

  @override
  Future<List<ReadPhoto>> pickSeveral({required int limit}) async {
    try {
      final files = await _picker.pickMultiImage(
        limit: limit,
        requestFullMetadata: false,
      );
      // Older Androids' own picker doesn't know the limit.
      return [for (final file in files.take(limit)) file.readAsBytes];
    } on Exception {
      return const [];
    }
  }

  @override
  Future<ReadPhoto?> take() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        requestFullMetadata: false,
      );
      return file?.readAsBytes;
    } on Exception {
      return null;
    }
  }
}
