import 'dart:async';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/clock/calendar_day.dart';
import '../../../core/photos/photo_link_renewal.dart';
import '../../events/event_start.dart';
import 'event_photo.dart';
import 'event_photo_failure.dart';
import 'event_photos_repository.dart';
import 'photo_album.dart';
import 'photos_pass.dart';
import 'supabase_event_photo_changes.dart';
import 'supabase_event_photo_store.dart';

/// Event photos read from Supabase: the table `event_photos` and the
/// server functions `photo_album` and `group_plus`, under their own rules.
class SupabaseEventPhotosRepository implements EventPhotosRepository {
  SupabaseEventPhotosRepository(this._client)
    : _changes = SupabaseEventPhotoChanges(_client);

  final SupabaseClient _client;
  final SupabaseEventPhotoChanges _changes;

  static const _columns =
      'id, event_id, user_id, width, height, is_cover, free, uploaded_at';

  @override
  Future<List<EventPhoto>> photos(String eventId) => _read(() async {
    final (rows, hidden) = await (
      _client
          .from('event_photos')
          .select(_columns)
          .eq('event_id', eventId)
          .not('uploaded_at', 'is', null)
          .order('uploaded_at', ascending: false)
          .order('id', ascending: true),
      _reported(),
    ).wait;
    final seen = [
      for (final row in rows)
        if (!hidden.contains(row['id'])) row,
    ];
    // A cover added without Rounds+ is one of the event's photos only once
    // the group has it, as in `photo_album`.
    final hidesFree =
        seen.any((row) => row['free'] as bool) && !await _hasPlus(eventId);
    return [
      for (final row in seen)
        if (!(hidesFree && row['free'] as bool)) EventPhoto.fromRow(row),
    ];
  });

  /// Whether the event's group has Rounds+ now.
  Future<bool> _hasPlus(String eventId) async {
    final event = await _client
        .from('events')
        .select('group_id')
        .eq('id', eventId)
        .maybeSingle();
    final groupId = event?['group_id'] as String?;
    return groupId != null && (await pass(groupId)).state == PhotosPassState.on;
  }

  @override
  Future<Map<String, String>> covers() => _read(() async {
    final (rows, reported) = await (
      _client
          .from('event_photos')
          .select('id, event_id')
          .eq('is_cover', true)
          .not('uploaded_at', 'is', null),
      _reported(),
    ).wait;
    return {
      for (final row in rows)
        if (!reported.contains(row['id']))
          row['event_id'] as String: row['id'] as String,
    };
  });

  /// The photos the person reported, which are hidden for them.
  Future<Set<Object?>> _reported() async {
    final rows = await _client
        .from('reports')
        .select('photo_id')
        .not('photo_id', 'is', null);
    return {for (final row in rows) row['photo_id']};
  }

  @override
  Future<PhotoAlbum> album(String groupId) => _read(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'photo_album',
      params: {'group_id': groupId},
    );
    return PhotoAlbum([
      for (final row in rows.cast<Map<String, dynamic>>()) _albumEvent(row),
    ]);
  });

  static AlbumEvent _albumEvent(Map<String, dynamic> row) {
    final eventId = row['event_id'] as String;
    return AlbumEvent(
      eventId: eventId,
      title: row['title'] as String,
      start: switch (row) {
        {'starts_at': final String at} => StartsAt(DateTime.parse(at)),
        {'starts_on': final String on} => StartsOn(CalendarDay.parse(on)),
        _ => null,
      },
      photoCount: (row['photo_count'] as num).toInt(),
      newest: [
        for (final photo in row['photos'] as List<dynamic>)
          EventPhoto.fromRow(photo as Map<String, dynamic>, eventId: eventId),
      ],
    );
  }

  @override
  Future<PhotosPass> pass(String groupId) => _read(() async {
    final pass = await _client.rpc<Map<String, dynamic>>(
      'group_plus',
      params: {'group_id': groupId},
    );
    return switch (pass['state']) {
      'active' || 'grace' => const PhotosPass(PhotosPassState.on),
      'lapsed' => PhotosPass(
        PhotosPassState.lapsed,
        endedAt: switch (pass['until']) {
          final String at => DateTime.parse(at),
          _ => null,
        },
      ),
      _ => const PhotosPass(PhotosPassState.never),
    };
  });

  @override
  Future<Map<String, Uri>> links(List<String> paths) => _read(() async {
    final links = await _client.storage
        .from(SupabaseEventPhotoStore.bucket)
        .createSignedUrlsResult(paths, photoLinkLife.inSeconds);
    return {
      for (final link in links)
        if (link case SignedUrlSuccess(:final path, :final signedUrl))
          path: Uri.parse(signedUrl),
    };
  });

  @override
  Future<Uint8List> file(String path) => _read(
    () => _client.storage.from(SupabaseEventPhotoStore.bucket).download(path),
  );

  @override
  Stream<String?> changes() => _changes.all();

  /// A refusal the server explains is its own kind; Storage's is notFound,
  /// since it says no more than that; no answer is offline.
  static Future<T> _read<T>(Future<T> Function() read) async {
    try {
      return await read();
    } on ParallelWaitError<Object?, (AsyncError?, AsyncError?)> catch (both) {
      throw _failure((both.errors.$1 ?? both.errors.$2)?.error);
    } on Exception catch (error) {
      throw _failure(error);
    }
  }

  static EventPhotoFailure _failure(Object? error) =>
      EventPhotoFailure(switch (error) {
        PostgrestException(:final code) => eventPhotoFailureKindForCode(code),
        StorageException(:final statusCode)
            when int.tryParse(statusCode ?? '') != null =>
          EventPhotoFailureKind.notFound,
        _ => EventPhotoFailureKind.offline,
      });
}
