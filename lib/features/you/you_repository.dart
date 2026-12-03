import 'you_profile.dart';

/// The signed-in person's own profile, for Your profile and Edit profile
/// (Sprint 11). Pay links are the money repository's (`set_pay_links`);
/// the photo's file is the profile photo store's, and only its path is
/// saved here.
///
/// Every call throws a [YouFailure] when it can't.
abstract interface class YouRepository {
  /// [personId]'s first name, birthday month and day, and photo path.
  Future<YouProfile> profile(String personId);

  /// Your own birth year, or null when you left it off.
  Future<int?> birthYear();

  /// Whether your group gets a heads-up a week before your birthday. On
  /// when the server has no answer yet.
  Future<bool> birthdayRemindersOn();

  /// Writes [changes] to [personId]'s own profile.
  Future<void> save(String personId, YouChanges changes);

  /// Points your profile at the photo at [path], or at none with null.
  Future<void> setPhoto(String? path);
}

/// Why your profile couldn't be read or saved.
enum YouProblem {
  /// The server refused a value: a name it can't show, or a birthday out
  /// of range. The form checks the birthday first, so this is the name.
  refused,

  /// Anything else, no connection included.
  unreachable,
}

class YouFailure implements Exception {
  const YouFailure(this.problem);

  final YouProblem problem;

  @override
  String toString() => 'YouFailure(${problem.name})';
}
