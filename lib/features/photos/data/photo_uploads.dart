import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/connectivity/connectivity_providers.dart';
import '../../../core/ids/id_maker_provider.dart';
import '../../../core/photos/photo_picker.dart' show ReadPhoto;
import 'event_photo_failure.dart';
import 'event_photo_providers.dart';
import 'photo_shrinker.dart';
import 'photo_upload.dart';

/// How many photos are made smaller and uploaded at a time.
const photoUploadsAtOnce = 2;

/// Every photo picked on this phone goes to its event through here: made
/// smaller, given a place, uploaded and shown to everyone. It belongs to
/// the app and not to a screen, so photos carry on when the person leaves
/// the event (photos-1, Builds 3).
///
/// Photos wait here in the order they were added, [photoUploadsAtOnce] on
/// their way at a time. While the phone is offline they wait, and go when
/// it is back. One that waits is made smaller ahead of its turn, one at a
/// time, so its tile has its picture while it waits (V2PhotosUploading,
/// V2PhotosOffline). One that fails stays, with why, for [PhotoUploads.retry] or
/// [PhotoUploads.giveUp]; the others carry on. One that lands leaves the
/// list, and [PhotoUploads.landed] says so.
///
/// They are the signed-in person's alone: when that changes, all of them
/// are dropped, so nobody sees or sends another person's photos. They
/// aren't kept when the app closes.
final photoUploadsProvider = NotifierProvider<PhotoUploads, List<PhotoUpload>>(
  PhotoUploads.new,
);

class PhotoUploads extends Notifier<List<PhotoUpload>> {
  final _landed = StreamController<PhotoLanded>.broadcast(sync: true);
  final _work = <String, _Work>{};
  int _running = 0;
  bool _readying = false;

  /// Each photo from this phone as everyone can see it, just before it
  /// leaves the list, so a grid can keep its place and a cover its
  /// picture.
  Stream<PhotoLanded> get landed => _landed.stream;

  @override
  List<PhotoUpload> build() {
    ref
      ..onDispose(_landed.close)
      ..listen(currentPersonProvider.select((person) => person?.id), (_, _) {
        _work.clear();
        state = const [];
      })
      ..listen(isOnlineProvider, (_, _) => _next());
    return const [];
  }

  /// Adds [photos] to the event, in order, and returns each one's key. The
  /// caller has checked that the person may add photos; the server checks
  /// again. Nothing is added when nobody is signed in.
  List<String> add(String eventId, List<ReadPhoto> photos) =>
      _add(eventId, photos, forCover: false);

  /// Adds a photo that becomes the event's cover once it lands, and returns
  /// its key, or null when nobody is signed in. A cover still on its way to
  /// the event is given up for it, so the last one picked is the one shown.
  /// For the host only, with or without Rounds+.
  String? addCover(String eventId, ReadPhoto photo) {
    giveUpCover(eventId);
    return _add(eventId, [photo], forCover: true).firstOrNull;
  }

  /// Gives up a cover still on its way to the event, or that failed.
  void giveUpCover(String eventId) {
    for (final upload in state) {
      if (upload.eventId == eventId && upload.forCover) giveUp(upload.key);
    }
  }

  List<String> _add(
    String eventId,
    List<ReadPhoto> photos, {
    required bool forCover,
  }) {
    if (ref.read(currentPersonProvider) == null) return const [];
    final ids = ref.read(idMakerProvider);
    final added = [
      for (final read in photos)
        (key: ids.newId(), work: _Work(read, photoId: ids.newId())),
    ];
    for (final (:key, :work) in added) {
      _work[key] = work;
    }
    state = [
      ...state,
      for (final (:key, work: _) in added)
        PhotoUpload(key: key, eventId: eventId, forCover: forCover),
    ];
    _next();
    _readyNext();
    return [for (final (:key, work: _) in added) key];
  }

  /// Tries a failed photo again, from the step it had reached.
  void retry(String key) {
    if (_upload(key)?.step != PhotoUploadStep.failed) return;
    _work[key]!.freshIdLeft = true;
    _show(key, PhotoUploadStep.waiting);
    _next();
  }

  /// Takes a photo out of the queue, wherever it is on its way, and gives
  /// back the place kept for it.
  void giveUp(String key) {
    final work = _work.remove(key);
    if (work == null) return;
    state = [
      for (final upload in state)
        if (upload.key != key) upload,
    ];
    if (work.started) unawaited(_giveBack(work.photoId));
    _next();
  }

  /// Starts waiting photos while there is room and the phone is online.
  void _next() {
    if (!ref.mounted || !_online) return;
    for (final upload in state) {
      if (_running >= photoUploadsAtOnce) return;
      if (upload.step != PhotoUploadStep.waiting) continue;
      final work = _work[upload.key]!;
      _running++;
      _show(upload.key, PhotoUploadStep.shrinking);
      unawaited(
        _send(upload, work).whenComplete(() {
          _running--;
          _next();
        }),
      );
    }
  }

  /// Takes one photo all the way. After every wait it looks whether the
  /// photo is still in the queue ([_has]): given up, or its person signed
  /// out, it goes no further.
  Future<void> _send(PhotoUpload upload, _Work work) async {
    final key = upload.key;
    try {
      final shrunk = await _shrunk(work);
      if (!_has(key, work)) return;
      _show(key, PhotoUploadStep.uploading, preview: shrunk.small);
      try {
        await _upLoad(upload, work, shrunk);
      } on EventPhotoFailure catch (failure) {
        // The place it had is gone: once more, under a fresh id.
        if (!_isPlaceLost(failure.kind, work) || !_has(key, work)) rethrow;
        work
          ..photoId = ref.read(idMakerProvider).newId()
          ..started = false
          ..freshIdLeft = false;
        await _upLoad(upload, work, shrunk);
      }
      if (!_has(key, work)) return;
      _landed.add((key: key, eventId: upload.eventId, photoId: work.photoId));
      _work.remove(key);
      state = [
        for (final other in state)
          if (other.key != key) other,
      ];
    } on EventPhotoFailure catch (failure) {
      if (!_has(key, work)) return;
      // Offline: it waits for the phone to be back, which starts it again.
      if (failure.kind == EventPhotoFailureKind.offline && !_online) {
        _show(key, PhotoUploadStep.waiting);
      } else {
        _show(key, PhotoUploadStep.failed, failure: failure.kind);
      }
    }
  }

  /// Makes the next waiting photo smaller ahead of its turn, and then the
  /// one after: one at a time, so the phone never holds more than one
  /// waiting photo at its full size. The phone needn't be online for it.
  void _readyNext() {
    if (!ref.mounted || _readying) return;
    for (final upload in state) {
      final work = _work[upload.key];
      if (work == null || work.readied) continue;
      if (upload.step != PhotoUploadStep.waiting) continue;
      work.readied = true;
      _readying = true;
      unawaited(
        _ready(upload.key, work).whenComplete(() {
          _readying = false;
          _readyNext();
        }),
      );
      return;
    }
  }

  Future<void> _ready(String key, _Work work) async {
    final ShrunkPhoto shrunk;
    try {
      shrunk = await _shrunk(work);
    } on EventPhotoFailure {
      // Its turn finds the same, and says why.
      return;
    }
    final upload = _has(key, work) ? _upload(key) : null;
    if (upload == null || upload.preview != null) return;
    _show(key, upload.step, failure: upload.failure, preview: shrunk.small);
  }

  /// The photo made ready to upload: made once, for whoever asks first,
  /// its turn or [_readyNext]. One that couldn't be made is tried again
  /// the next time it is asked for.
  Future<ShrunkPhoto> _shrunk(_Work work) =>
      work.shrinking ??= _shrink(work).onError<EventPhotoFailure>((failure, _) {
        work.shrinking = null;
        throw failure;
      });

  Future<ShrunkPhoto> _shrink(_Work work) async {
    final Uint8List original;
    try {
      original = await work.read();
    } on Exception {
      throw const EventPhotoFailure(EventPhotoFailureKind.unreadable);
    }
    return ref.read(photoShrinkerProvider).shrink(original);
  }

  /// The server's three steps. Safe to run again from the top.
  Future<void> _upLoad(
    PhotoUpload upload,
    _Work work,
    ShrunkPhoto shrunk,
  ) async {
    final store = ref.read(eventPhotoStoreProvider);
    final photoId = work.photoId;
    await store.start(
      eventId: upload.eventId,
      photoId: photoId,
      width: shrunk.width,
      height: shrunk.height,
      forCover: upload.forCover,
    );
    work.started = true;
    if (!_has(upload.key, work)) {
      // Given up while the place was being kept, so [giveUp] didn't know.
      return _giveBack(photoId);
    }
    for (final (small, jpeg) in [(true, shrunk.small), (false, shrunk.photo)]) {
      await store.upload(
        eventId: upload.eventId,
        photoId: photoId,
        small: small,
        jpeg: jpeg,
      );
      if (!_has(upload.key, work)) return;
    }
    await store.finish(photoId);
  }

  /// Whether the photo should start again under a fresh id: its place
  /// can't be used, or was dropped before it finished.
  static bool _isPlaceLost(EventPhotoFailureKind kind, _Work work) =>
      work.freshIdLeft &&
      (kind == EventPhotoFailureKind.placeLost ||
          kind == EventPhotoFailureKind.notFound && work.started);

  /// Best effort: the server drops an unfinished place by itself after a
  /// day.
  Future<void> _giveBack(String photoId) async {
    if (!ref.mounted) return;
    try {
      await ref.read(eventPhotoStoreProvider).remove(photoId);
    } on EventPhotoFailure {
      return;
    }
  }

  /// Whether the phone is online. Until it has said, it is taken to be.
  bool get _online => ref.read(isOnlineProvider).value ?? true;

  bool _has(String key, _Work work) =>
      ref.mounted && identical(_work[key], work);

  PhotoUpload? _upload(String key) {
    for (final upload in state) {
      if (upload.key == key) return upload;
    }
    return null;
  }

  void _show(
    String key,
    PhotoUploadStep step, {
    EventPhotoFailureKind? failure,
    Uint8List? preview,
  }) {
    state = [
      for (final upload in state)
        if (upload.key == key)
          upload.at(step, failure: failure, preview: preview)
        else
          upload,
    ];
  }
}

/// What the queue holds for a photo and no screen needs.
class _Work {
  _Work(this.read, {required this.photoId});

  final ReadPhoto read;

  /// The photo's id on the server.
  String photoId;

  /// Whether the server has kept a place for [photoId].
  bool started = false;

  /// Whether it may still start again under a fresh id: once a try.
  bool freshIdLeft = true;

  /// The photo being made smaller, or made: kept from the first time, so
  /// neither its turn nor a retry shrinks it again.
  Future<ShrunkPhoto>? shrinking;

  /// Whether it has been made smaller ahead of its turn, or tried.
  bool readied = false;
}
