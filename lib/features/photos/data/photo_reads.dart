import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../../core/auth/auth_providers.dart';
import '../../../core/photos/person_photo_providers.dart';
import '../../../core/photos/photo_link_renewal.dart';
import '../../../core/state/no_retry.dart';
import 'event_photo.dart';
import 'event_photos_repository.dart';
import 'photo_album.dart';
import 'photo_links.dart';
import 'photo_uploads.dart';
import 'photos_pass.dart';
import 'supabase_event_photos_repository.dart';

/// What the photo screens read through.
final eventPhotosRepositoryProvider = Provider<EventPhotosRepository>(
  (ref) => SupabaseEventPhotosRepository(Supabase.instance.client),
);

/// An event's photos, by the event's id, newest first. Watch
/// [liveEventPhotosProvider] beside it and it keeps itself current;
/// invalidate it after removing or reporting one.
final eventPhotosProvider = FutureProvider.autoDispose
    .family<List<EventPhoto>, String>((ref, eventId) {
      _signedIn(ref);
      return ref.watch(eventPhotosRepositoryProvider).photos(eventId);
    }, retry: noAutomaticRetry);

/// A group's album, by the group's id: the album, its Crew card and its
/// Group settings row. [livePhotoAlbumProvider] keeps it current.
final photoAlbumProvider = FutureProvider.autoDispose
    .family<PhotoAlbum, String>((ref, groupId) {
      _signedIn(ref);
      return ref.watch(eventPhotosRepositoryProvider).album(groupId);
    }, retry: noAutomaticRetry);

/// Whether a group may add photos, by the group's id. A pass that runs out
/// says nothing, so it is read each time a screen that shows it opens.
final photosPassProvider = FutureProvider.autoDispose
    .family<PhotosPass, String>((ref, groupId) {
      _signedIn(ref);
      return ref.watch(eventPhotosRepositoryProvider).pass(groupId);
    }, retry: noAutomaticRetry);

/// Hears an event's photos live, by the event's id, while something
/// watches it (`WhileShown`): a friend's new photo, one removed, and this
/// phone's own the moment it lands each read the event's photos again,
/// keeping what shows while they do.
final liveEventPhotosProvider = Provider.autoDispose.family<void, String>((
  ref,
  eventId,
) {
  _onChange(ref, (changed) {
    if (changed == null || changed == eventId) {
      ref.invalidate(eventPhotosProvider(eventId));
    }
  });
});

/// The same for a group's album. Any photo the person may see counts: the
/// change doesn't say which group its event is in.
final livePhotoAlbumProvider = Provider.autoDispose.family<void, String>(
  (ref, groupId) =>
      _onChange(ref, (_) => ref.invalidate(photoAlbumProvider(groupId))),
);

/// Calls [read] with the event whose photos changed, or null for any.
void _onChange(Ref ref, void Function(String? eventId) read) {
  final heard = ref.watch(eventPhotosRepositoryProvider).changes().listen(read);
  final landed = ref
      .watch(photoUploadsProvider.notifier)
      .landed
      .listen((photo) => read(photo.eventId));
  ref
    ..onDispose(heard.cancel)
    ..onDispose(landed.cancel);
}

/// The one reader every link goes through, so a grid's go together.
final _photoLinksProvider = Provider<PhotoLinks>(
  (ref) => PhotoLinks(ref.watch(eventPhotosRepositoryProvider).links),
);

/// The picture at a file's path (`EventPhoto.path` or `.smallPath`), or
/// null when it is gone. Kept while the same person is signed in, so
/// scrolling back shows it at once, and linked again when links grow old
/// (`photoLinkRenewalProvider`).
final eventPhotoImageProvider = FutureProvider.family<ImageProvider?, String>((
  ref,
  path,
) async {
  _signedIn(ref);
  ref.watch(photoLinkRenewalProvider);
  final make = ref.watch(photoImageMakerProvider);
  final link = await ref.watch(_photoLinksProvider).link(path);
  return link == null ? null : make(link);
}, retry: noAutomaticRetry);

/// Reads again when someone else signs in.
void _signedIn(Ref ref) =>
    ref.watch(currentPersonProvider.select((person) => person?.id));
