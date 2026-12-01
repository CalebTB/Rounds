/// Who the signed-in person has blocked. Only this knows the `blocks`
/// table. A block is read by its blocker alone: the blocked person can't
/// tell.
abstract interface class BlocksRepository {
  /// Whether [blockerId] has blocked [personId].
  ///
  /// Throws a [MemberActionFailure] when it can't be read.
  Future<bool> isBlocked({required String blockerId, required String personId});

  /// [blockerId] blocks [personId]. Blocking twice is the same as once.
  ///
  /// Throws a [MemberActionFailure] when it can't be saved.
  Future<void> block({required String blockerId, required String personId});

  /// [blockerId] unblocks [personId]. Unblocking someone not blocked
  /// changes nothing.
  ///
  /// Throws a [MemberActionFailure] when it can't be saved.
  Future<void> unblock({required String blockerId, required String personId});
}

/// A block, unblock or report that didn't go, or a block that couldn't be
/// read: no connection, or the server refused.
class MemberActionFailure implements Exception {
  const MemberActionFailure();

  @override
  String toString() => 'MemberActionFailure';
}
