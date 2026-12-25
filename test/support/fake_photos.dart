import 'dart:async';
import 'dart:typed_data';

import 'package:rounds/core/photos/photo_picker.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/crew/group_photo_store.dart';

/// The phone's camera and photo picker, answering with [photo] (null: the
/// person backed out).
class FakePhotoPicker implements PhotoPicker {
  FakePhotoPicker({this.photo});

  Uint8List? photo;

  /// Every source asked for, and the largest side asked for.
  final asked = <PhotoSource>[];
  int? maxSideAsked;

  @override
  Future<Uint8List?> pick(PhotoSource source, {required int maxSide}) async {
    asked.add(source);
    maxSideAsked = maxSide;
    return photo;
  }

  /// What [pickSeveral] answers with, up to its limit, and the limit asked
  /// for.
  List<Uint8List> several = const [];
  int? limitAsked;

  @override
  Future<List<ReadPhoto>> pickSeveral({required int limit}) async {
    asked.add(PhotoSource.library);
    limitAsked = limit;
    return [for (final photo in several.take(limit)) () async => photo];
  }

  @override
  Future<ReadPhoto?> take() async {
    asked.add(PhotoSource.camera);
    final taken = photo;
    return taken == null ? null : () async => taken;
  }
}

/// A tiny JPEG-ish photo for tests: the bytes are never decoded.
final testPhotoBytes = Uint8List.fromList(const [0xFF, 0xD8, 0xFF, 0xD9]);

/// Group photos in memory. A link is a made-up URL that names the path;
/// no network is touched, so `GroupMark` shows the letter tile in tests
/// unless a test gives an image of its own.
class FakeGroupPhotoStore implements GroupPhotoStore {
  CrewFailure? uploadFailure;
  CrewFailure? linkFailure;
  Completer<void>? hold;

  /// Path to bytes, for every photo uploaded and not deleted.
  final stored = <String, Uint8List>{};
  final deleted = <String>[];
  var _made = 0;

  @override
  Future<String> upload(String groupId, Uint8List jpeg) async {
    await hold?.future;
    final failure = uploadFailure;
    if (failure != null) throw failure;
    final path = '$groupId/photo-${++_made}.jpg';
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
    await hold?.future;
    final failure = linkFailure;
    if (failure != null) throw failure;
    return Uri.parse('https://photos.test/$path');
  }
}
