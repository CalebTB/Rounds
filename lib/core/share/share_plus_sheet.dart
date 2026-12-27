import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:share_plus/share_plus.dart';

import 'share_sheet.dart';

/// The share sheet through `share_plus`: `UIActivityViewController` on
/// iPhone, the `ACTION_SEND` chooser on Android.
class SharePlusSheet implements ShareSheet {
  const SharePlusSheet();

  @override
  Future<void> shareText(String text, {Rect? origin}) async {
    await SharePlus.instance.share(
      ShareParams(text: text, sharePositionOrigin: origin),
    );
  }

  @override
  Future<void> sharePhoto(
    Uint8List jpeg, {
    required String name,
    Rect? origin,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(jpeg, mimeType: _jpeg, name: name)],
        // A file made from bytes has no name of its own on the phone.
        fileNameOverrides: [name],
        sharePositionOrigin: origin,
      ),
    );
  }

  static const _jpeg = 'image/jpeg';
}
