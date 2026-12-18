import 'profile_draft.dart';

/// The signed-in person's own profile.
abstract interface class ProfileRepository {
  /// Whether [personId] has made their profile yet, birthday included.
  ///
  /// A profile made on the website has a name and no birthday (Sprint 18,
  /// Builds line 14): it counts as not made, so setup sends them to Your
  /// profile for their birthday before they land. Saving it there fills
  /// the row in.
  ///
  /// A refused read throws the server's error with its SQLSTATE as its
  /// code.
  Future<bool> hasProfile(String personId);

  /// Saves [personId]'s own profile, made for the first time or changed
  /// (back from Join or start a group, then Continue again). Never reads it
  /// back: nobody can read `birth_year`.
  ///
  /// Throws a [ProfileSaveFailure] when it can't.
  Future<void> saveProfile(String personId, ProfileDraft profile);
}

/// Why a profile didn't save, in words a screen can say.
enum ProfileSaveProblem {
  /// The server refused a value: a name it can't show (made only of
  /// invisible characters, with a text-direction control, or too long), or
  /// a birthday out of range. The screen checks the birthday before it
  /// saves, so this is worded as the name.
  refused,

  /// Anything else, no connection included.
  unreachable,
}

class ProfileSaveFailure implements Exception {
  const ProfileSaveFailure(this.problem);

  final ProfileSaveProblem problem;

  @override
  String toString() => 'ProfileSaveFailure(${problem.name})';
}
