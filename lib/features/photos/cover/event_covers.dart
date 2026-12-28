import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/state/no_retry.dart';
import '../../../core/theme/timing.dart';
import '../data/event_photo_failure.dart';
import '../data/event_photo_providers.dart';
import '../data/photo_reads.dart';
import '../data/photo_upload.dart';
import '../data/photo_uploads.dart';

/// Every cover the signed-in person can see: the photo's id by its
/// event's. One read for Home, the Events tab and the event, so an event
/// opens with its picture already there (Motion 61).
///
/// Kept while the same person is signed in. This phone's own changes show
/// in it at once; watch [liveEventCoversProvider] beside it for everyone
/// else's.
final eventCoversProvider =
    AsyncNotifierProvider<EventCovers, Map<String, String>>(
      EventCovers.new,
      retry: noAutomaticRetry,
    );

class EventCovers extends AsyncNotifier<Map<String, String>> {
  @override
  Future<Map<String, String>> build() async {
    final person = ref.watch(currentPersonProvider.select((one) => one?.id));
    if (person == null) return const {};
    final landed = ref
        .watch(photoUploadsProvider.notifier)
        .landed
        .listen(_onLanded);
    ref.onDispose(landed.cancel);
    return ref.watch(eventPhotosRepositoryProvider).covers();
  }

  /// A cover from this phone is up: it is the event's from here on, under
  /// the picture it had while it was on its way.
  void _onLanded(PhotoLanded landed) {
    for (final upload in ref.read(photoUploadsProvider)) {
      if (upload.key != landed.key || !upload.forCover) continue;
      final preview = upload.preview;
      if (preview != null) {
        ref.read(_previewsProvider.notifier).keep(landed.photoId, preview);
      }
      _has(landed.eventId, landed.photoId);
    }
  }

  /// Makes [photoId], one of the event's photos, its cover, or takes the
  /// cover off with null, the one still on its way from this phone as
  /// well. Throws an `EventPhotoFailure` when the server didn't, and then
  /// nothing has changed.
  Future<void> choose(String eventId, String? photoId) async {
    await ref
        .read(eventPhotoStoreProvider)
        .setCover(eventId: eventId, photoId: photoId);
    if (!ref.mounted) return;
    ref.read(photoUploadsProvider.notifier).giveUpCover(eventId);
    _has(eventId, photoId);
  }

  /// What shows changes now, and what the server has is read after it.
  void _has(String eventId, String? photoId) {
    state = AsyncData({
      for (final MapEntry(:key, :value) in (state.value ?? const {}).entries)
        if (key != eventId) key: value,
      eventId: ?photoId,
    });
    ref
      ..invalidateSelf()
      ..invalidate(eventPhotosProvider(eventId));
  }
}

/// Whether a screen has waited long enough for [eventCoversProvider]: the
/// covers have been read, can't be, or have taken [LoadingTiming.coversFor].
/// A screen of cards waits for it before it first shows, so no card grows a
/// picture after that. One that fails or is slow leaves the covers out, and
/// they show if they come. Once true it stays so while a screen watches it.
final eventCoversKnownProvider =
    NotifierProvider.autoDispose<EventCoversKnown, bool>(EventCoversKnown.new);

class EventCoversKnown extends Notifier<bool> {
  @override
  bool build() {
    final read = ref.watch(
      eventCoversProvider.select(
        (covers) => covers.hasValue || covers.hasError,
      ),
    );
    if (read || (stateOrNull ?? false)) return true;
    final waited = Timer(LoadingTiming.coversFor, () => state = true);
    ref.onDispose(waited.cancel);
    return false;
  }
}

/// Hears covers change live, while something watches it (`WhileShown`): a
/// new cover, one changed, and one that went with its photo.
final liveEventCoversProvider = Provider.autoDispose<void>((ref) {
  final heard = ref
      .watch(eventPhotosRepositoryProvider)
      .changes()
      .listen((_) => ref.invalidate(eventCoversProvider));
  ref.onDispose(heard.cancel);
});

/// The pictures of the covers that went up from this phone, by photo, so
/// one shows without a gap while the server's copy loads.
final _previewsProvider = NotifierProvider<_Previews, Map<String, Uint8List>>(
  _Previews.new,
);

class _Previews extends Notifier<Map<String, Uint8List>> {
  @override
  Map<String, Uint8List> build() {
    ref.watch(currentPersonProvider.select((person) => person?.id));
    return const {};
  }

  void keep(String photoId, Uint8List preview) =>
      state = {...state, photoId: preview};
}

/// An event's cover as this phone has it now.
@immutable
class EventCover {
  const EventCover({
    this.photoId,
    this.photoPreview,
    this.uploadKey,
    this.uploadPreview,
    this.step,
    this.failure,
  });

  /// The cover everyone sees, and its small copy when it went up from this
  /// phone.
  final String? photoId;
  final Uint8List? photoPreview;

  /// A new one on its way from this phone, or that failed: its key in the
  /// queue, its small copy once that is made, where it is, and why it
  /// failed.
  final String? uploadKey;
  final Uint8List? uploadPreview;
  final PhotoUploadStep? step;
  final EventPhotoFailureKind? failure;

  bool get uploading => step != null && !failed;
  bool get failed => step == PhotoUploadStep.failed;

  /// Whether a card has a picture to leave room for: the cover everyone
  /// sees, or a new one of this phone's on its way.
  bool get onCards => photoId != null || uploading;

  /// Whether the event has one at its top: one that failed as well, to say
  /// so there (V2CoverFailed).
  bool get onEvent => photoId != null || step != null;

  @override
  bool operator ==(Object other) =>
      other is EventCover &&
      other.photoId == photoId &&
      identical(other.photoPreview, photoPreview) &&
      other.uploadKey == uploadKey &&
      identical(other.uploadPreview, uploadPreview) &&
      other.step == step &&
      other.failure == failure;

  @override
  int get hashCode => Object.hash(
    photoId,
    photoPreview,
    uploadKey,
    uploadPreview,
    step,
    failure,
  );
}

/// An event's cover, by the event's id.
final eventCoverProvider = Provider.autoDispose.family<EventCover, String>((
  ref,
  eventId,
) {
  final photoId = ref.watch(
    eventCoversProvider.select((covers) => covers.value?[eventId]),
  );
  final photoPreview = photoId == null
      ? null
      : ref.watch(_previewsProvider.select((all) => all[photoId]));
  final upload = ref.watch(
    photoUploadsProvider.select((queue) {
      for (final one in queue.reversed) {
        if (one.eventId == eventId && one.forCover) return one;
      }
      return null;
    }),
  );
  return EventCover(
    photoId: photoId,
    photoPreview: photoPreview,
    uploadKey: upload?.key,
    uploadPreview: upload?.preview,
    step: upload?.step,
    failure: upload?.failure,
  );
});
