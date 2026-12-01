import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/ids/id_maker.dart';
import 'crew_failure.dart';
import 'group_photo_store.dart';

/// Group photos in Storage's private `group-photos` bucket. Storage's own
/// policies let only the group's owner write under `<group id>/` and only
/// its active members read there. Each upload gets a fresh file name, so a
/// phone holding the old photo's link never shows the new one's bytes
/// under it.
class SupabaseGroupPhotoStore implements GroupPhotoStore {
  SupabaseGroupPhotoStore(this._client, this._ids);

  final SupabaseClient _client;
  final IdMaker _ids;

  static const bucket = 'group-photos';

  StorageFileApi get _files => _client.storage.from(bucket);

  @override
  Future<String> upload(String groupId, Uint8List jpeg) async {
    final path = '$groupId/${_ids.newId()}.jpg';
    try {
      await _files.uploadBinary(
        path,
        jpeg,
        fileOptions: const FileOptions(contentType: 'image/jpeg'),
      );
      return path;
    } on StorageException catch (error) {
      throw CrewFailure(
        error.statusCode == '403'
            ? CrewProblem.notTheOwner
            : CrewProblem.unreachable,
      );
    } on Exception {
      throw const CrewFailure(CrewProblem.unreachable);
    }
  }

  @override
  Future<void> delete(String path) async {
    try {
      await _files.remove([path]);
    } on Exception {
      // Left behind: wasted space only, never shown.
    }
  }

  @override
  Future<Uri> link(String path) async {
    try {
      final url = await _files.createSignedUrl(
        path,
        groupPhotoLinkLife.inSeconds,
      );
      return Uri.parse(url);
    } on StorageException {
      throw const CrewFailure(CrewProblem.notAMember);
    } on Exception {
      throw const CrewFailure(CrewProblem.unreachable);
    }
  }
}
