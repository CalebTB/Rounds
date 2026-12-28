import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/photo_reads.dart';
import '../data/photos_pass.dart';

/// How many photos each of a group's events has, by the event's id, for
/// "8 went · 18 photos" on a past event's card (V2EventsPastCover,
/// V2HomeCover). An event with none has no entry.
///
/// Empty until they are read, when they can't be, and in a group without
/// Rounds+, whose cards say nothing about photos.
final eventPhotoCountsProvider = Provider.autoDispose
    .family<Map<String, int>, String>((ref, groupId) {
      final pass = ref.watch(photosPassProvider(groupId)).value;
      if (pass?.state != PhotosPassState.on) return const {};
      final album = ref.watch(photoAlbumProvider(groupId)).value;
      return {
        for (final event in album?.events ?? const <Never>[])
          event.eventId: event.photoCount,
      };
    });

/// Reads [eventPhotoCountsProvider] again, as a pull down does.
void refreshEventPhotoCounts(WidgetRef ref, String groupId) => ref
  ..invalidate(photosPassProvider(groupId))
  ..invalidate(photoAlbumProvider(groupId));
