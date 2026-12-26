import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:rounds/core/share/share_sheet.dart';

/// A share sheet that records what would have been shared. With [error]
/// set, each share fails with it.
class FakeShareSheet implements ShareSheet {
  final shared = <String>[];
  final origins = <Rect?>[];
  Object? error;

  /// Each picture shared, by the name it was given, and its bytes.
  final photos = <String, Uint8List>{};

  @override
  Future<void> shareText(String text, {Rect? origin}) async {
    shared.add(text);
    origins.add(origin);
    final failure = error;
    if (failure != null) throw failure;
  }

  @override
  Future<void> sharePhoto(
    Uint8List jpeg, {
    required String name,
    Rect? origin,
  }) async {
    photos[name] = jpeg;
    origins.add(origin);
    final failure = error;
    if (failure != null) throw failure;
  }
}
