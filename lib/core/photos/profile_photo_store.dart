import 'dart:typed_data';
import 'photo_link_renewal.dart';

/// Profile photos in Storage's private `profile-photos` bucket. Only this
/// knows the bucket. A photo's path is `<person id>/<file>`; only its
/// person can upload or delete one, and only they and their active
/// crewmates can read one (Sprint 11).
abstract interface class ProfilePhotoStore {
  /// Uploads [jpeg] as a new photo for [personId] and returns its path.
  /// The person still shows their old photo until the path is saved
  /// (`set_profile_photo`, through the profile's repository).
  ///
  /// Throws a `ProfilePhotoFailure`.
  Future<String> upload(String personId, Uint8List jpeg);

  /// Deletes the photo at [path], once the profile no longer points at it.
  /// Never fails: a photo left behind is only wasted space.
  Future<void> delete(String path);

  /// A link the phone can load the photo at [path] from, good for
  /// [profilePhotoLinkLife].
  ///
  /// Throws a `ProfilePhotoFailure`.
  Future<Uri> link(String path);
}

/// Why a profile photo couldn't be stored or read.
enum ProfilePhotoProblem { refused, unreachable }

class ProfilePhotoFailure implements Exception {
  const ProfilePhotoFailure(this.problem);

  final ProfilePhotoProblem problem;

  @override
  String toString() => 'ProfilePhotoFailure(${problem.name})';
}

/// How long a profile photo's link works: [photoLinkLife]. The links are
/// made again when the app comes back (`photoLinkRenewalProvider`).
const profilePhotoLinkLife = photoLinkLife;

/// The longest side of an uploaded profile photo, in pixels: three times
/// the largest avatar it fills (`avatar-lg`), so it stays sharp on a 3x
/// phone.
const profilePhotoMaxSide = 512;
