import 'dart:typed_data';

import 'event_photo.dart';
import 'photo_album.dart';
import 'photos_pass.dart';

/// What the photo screens read. Adding, removing and reporting are
/// `EventPhotoStore`'s.
///
/// The server decides what each person gets: nothing from an event they
/// can't open, by someone they blocked, or, here, a photo they reported.
/// Every failure is an `EventPhotoFailure`.
abstract interface class EventPhotosRepository {
  /// An event's photos, newest first.
  Future<List<EventPhoto>> photos(String eventId);

  /// The cover of every event the person can open that has one: the
  /// photo's id by the event's.
  Future<Map<String, String>> covers();

  /// A group's album, newest event first.
  Future<PhotoAlbum> album(String groupId);

  /// Whether a group may add photos.
  Future<PhotosPass> pass(String groupId);

  /// Links to open the files [paths] with, by path, for `photoLinkLife`.
  /// A file that is gone, or that the person may no longer open, is left
  /// out.
  Future<Map<String, Uri>> links(List<String> paths);

  /// A photo's file itself, to save or share.
  Future<Uint8List> file(String path);

  /// Fires when photos may have changed: with the event's id for a new
  /// photo or cover, and with null when any may have (one removed, or the
  /// connection back). Never fails.
  Stream<String?> changes();
}
