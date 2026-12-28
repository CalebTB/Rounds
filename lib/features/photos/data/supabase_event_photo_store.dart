import 'dart:io' show HttpStatus;
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'event_photo_failure.dart';
import 'event_photo_store.dart';

/// Event photos on Supabase: the server functions `start_event_photo`,
/// `finish_event_photo`, `remove_event_photo`, `set_event_cover` and
/// `report_event_photo`, and the private bucket `event-photos`, whose policies let a person upload only into a place
/// they kept.
///
/// A server function's error is read by its SQLSTATE alone, and Storage's
/// by its status; no answer at all is `offline`.
class SupabaseEventPhotoStore implements EventPhotoStore {
  SupabaseEventPhotoStore(this._client);

  final SupabaseClient _client;

  static const bucket = 'event-photos';

  @override
  Future<void> start({
    required String eventId,
    required String photoId,
    required int width,
    required int height,
    required bool forCover,
  }) => _call('start_event_photo', {
    'event_id': eventId,
    'photo_id': photoId,
    'width': width,
    'height': height,
    'for_cover': forCover,
  });

  @override
  Future<void> upload({
    required String eventId,
    required String photoId,
    required bool small,
    required Uint8List jpeg,
  }) async {
    try {
      await _client.storage
          .from(bucket)
          .uploadBinary(
            eventPhotoPath(eventId: eventId, photoId: photoId, small: small),
            jpeg,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
    } on StorageException catch (error) {
      switch (int.tryParse(error.statusCode ?? '')) {
        // There already, from a try whose answer was lost.
        case HttpStatus.conflict:
          return;
        case HttpStatus.forbidden:
          throw const EventPhotoFailure(EventPhotoFailureKind.placeLost);
        // No answer: the client puts the lost connection's own name where
        // the status goes.
        case null:
          throw const EventPhotoFailure(EventPhotoFailureKind.offline);
        case _:
          throw const EventPhotoFailure(EventPhotoFailureKind.refused);
      }
    } on Exception {
      throw const EventPhotoFailure(EventPhotoFailureKind.offline);
    }
  }

  @override
  Future<void> finish(String photoId) =>
      _call('finish_event_photo', {'photo_id': photoId});

  @override
  Future<void> remove(String photoId) =>
      _call('remove_event_photo', {'photo_id': photoId});

  @override
  Future<void> setCover({required String eventId, required String? photoId}) =>
      _call('set_event_cover', {'event_id': eventId, 'photo_id': photoId});

  @override
  Future<void> report(String photoId) =>
      _call('report_event_photo', {'photo_id': photoId});

  Future<void> _call(String function, Map<String, Object?> params) async {
    try {
      await _client.rpc<void>(function, params: params);
    } on PostgrestException catch (error) {
      throw EventPhotoFailure(eventPhotoFailureKindForCode(error.code));
    } on Exception {
      throw const EventPhotoFailure(EventPhotoFailureKind.offline);
    }
  }
}
