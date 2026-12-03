import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../ids/id_maker.dart';
import 'profile_photo_store.dart';

/// Profile photos in Storage's private `profile-photos` bucket. Storage's
/// own policies let only the person write under `<person id>/` and only
/// they and their active crewmates read there. Each upload gets a fresh
/// file name, so a phone holding the old photo's link never shows the new
/// one's bytes under it.
class SupabaseProfilePhotoStore implements ProfilePhotoStore {
  SupabaseProfilePhotoStore(this._client, this._ids);

  final SupabaseClient _client;
  final IdMaker _ids;

  static const bucket = 'profile-photos';

  StorageFileApi get _files => _client.storage.from(bucket);

  @override
  Future<String> upload(String personId, Uint8List jpeg) async {
    final path = '$personId/${_ids.newId()}.jpg';
    try {
      await _files.uploadBinary(
        path,
        jpeg,
        fileOptions: const FileOptions(contentType: 'image/jpeg'),
      );
      return path;
    } on StorageException catch (error) {
      throw ProfilePhotoFailure(
        error.statusCode == '403'
            ? ProfilePhotoProblem.refused
            : ProfilePhotoProblem.unreachable,
      );
    } on Exception {
      throw const ProfilePhotoFailure(ProfilePhotoProblem.unreachable);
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
        profilePhotoLinkLife.inSeconds,
      );
      return Uri.parse(url);
    } on StorageException {
      throw const ProfilePhotoFailure(ProfilePhotoProblem.refused);
    } on Exception {
      throw const ProfilePhotoFailure(ProfilePhotoProblem.unreachable);
    }
  }
}
