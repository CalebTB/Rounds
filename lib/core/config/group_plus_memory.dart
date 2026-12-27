/// Whether each of a person's groups had Rounds+ when the phone last
/// asked, kept on the phone (limits and search plan, Decided 18): so what
/// only a Rounds+ group shows is there at once when Rounds opens, before
/// the server has answered. Only this knows where it is kept.
///
/// It is one person's at a time. What it holds for anyone else is never
/// read, and goes when another person's answer is kept.
abstract interface class GroupPlusMemory {
  /// Whether [groupId] had Rounds+ when [personId]'s phone last asked, or
  /// null when it never did, or it can't be read.
  Future<bool?> read({required String personId, required String groupId});

  /// Keeps the server's latest answer for [groupId], and drops whatever is
  /// kept for anyone but [personId].
  Future<void> remember({
    required String personId,
    required String groupId,
    required bool hasPlus,
  });

  /// Forgets everything kept for [personId], when they sign out.
  Future<void> forget(String personId);
}
