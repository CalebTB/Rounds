import 'dart:typed_data';

/// The group photos in Storage's private `group-photos` bucket. Only this
/// knows the bucket. A photo's path is `<group id>/<file>`; only the
/// group's owner can upload or delete one, and only its active members can
/// read one.
abstract interface class GroupPhotoStore {
  /// Uploads [jpeg] as a new photo for [groupId] and returns its path. The
  /// group still shows its old photo until `CrewRepository.setGroupPhoto`.
  ///
  /// Throws a `CrewFailure`: notTheOwner or unreachable.
  Future<String> upload(String groupId, Uint8List jpeg);

  /// Deletes the photo at [path], once the group no longer points at it.
  /// Never fails: a photo left behind is only wasted space.
  Future<void> delete(String path);

  /// A link the phone can load the photo at [path] from, good for a while
  /// (`GroupPhotoStore.linkLife`).
  ///
  /// Throws a `CrewFailure`: notAMember or unreachable.
  Future<Uri> link(String path);
}

/// How long a photo's link works. Longer than a phone keeps the app open,
/// so a link never runs out on screen.
const groupPhotoLinkLife = Duration(days: 7);

/// The longest side of an uploaded group photo, in pixels: three times the
/// largest tile it fills, so it stays sharp on a 3x phone.
const groupPhotoMaxSide = 1024;
