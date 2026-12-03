import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/photos/profile_photo_store.dart';

/// Profile photos in memory. A link is a made-up URL that names the path;
/// no network is touched.
class FakeProfilePhotoStore implements ProfilePhotoStore {
  ProfilePhotoFailure? uploadFailure;
  ProfilePhotoFailure? linkFailure;
  Completer<void>? hold;

  /// Path to bytes, for every photo uploaded and not deleted.
  final stored = <String, Uint8List>{};
  final deleted = <String>[];

  /// Every path a link was asked for.
  final linked = <String>[];
  var _made = 0;

  @override
  Future<String> upload(String personId, Uint8List jpeg) async {
    await hold?.future;
    final failure = uploadFailure;
    if (failure != null) throw failure;
    final path = '$personId/photo-${++_made}.jpg';
    stored[path] = jpeg;
    return path;
  }

  @override
  Future<void> delete(String path) async {
    deleted.add(path);
    stored.remove(path);
  }

  @override
  Future<Uri> link(String path) async {
    linked.add(path);
    await hold?.future;
    final failure = linkFailure;
    if (failure != null) throw failure;
    return Uri.parse('https://photos.test/$path');
  }
}

/// A one-pixel PNG, so a test photo really decodes.
final _onePixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

/// The image a face loads in tests, in place of the network: one pixel,
/// told apart by the [link] it stands for. Like any image it only finishes
/// loading in `tester.runAsync`, so until then the face shows its initial.
class TestPhoto extends MemoryImage {
  TestPhoto(this.link) : super(_onePixel);

  final Uri link;

  @override
  bool operator ==(Object other) => other is TestPhoto && other.link == link;

  @override
  int get hashCode => link.hashCode;
}

/// A photo that can't load, as a broken or expired link is.
class BrokenTestPhoto extends MemoryImage {
  BrokenTestPhoto() : super(Uint8List.fromList(const [0, 1, 2, 3]));
}
