/// Where everyone's profile photo is kept: the path of each photo the
/// signed-in person can see (themself and their active crewmates), by
/// person id. Someone with no photo is absent.
abstract interface class ProfilePhotoPaths {
  /// Throws when the paths can't be read.
  Future<Map<String, String>> read();
}
