/// Why something about a group's pass didn't work.
enum PassFailureKind {
  /// The group has Rounds+ already, whoever bought it (RD094).
  alreadyOn,

  /// The person pays for as many groups as Apple can tell apart (RD095).
  noSlot,

  /// This server takes no test passes (RD096). Live never does.
  testOff,

  /// No such group, not a member of it, or nobody signed in (RD006,
  /// RD001).
  notAMember,

  /// No answer from the server.
  offline,

  /// The server refused for any other reason, or its answer can't be read.
  refused,
}

/// A call about a group's pass that didn't work.
class PassFailure implements Exception {
  const PassFailure(this.kind);

  final PassFailureKind kind;

  @override
  String toString() => 'PassFailure(${kind.name})';
}

/// The failure a server error code means: the SQLSTATE the server raised,
/// as plus-1's migrations list them. Only the code is read, never the
/// message.
PassFailureKind passFailureKindForCode(String? code) => switch (code) {
  'RD094' => PassFailureKind.alreadyOn,
  'RD095' => PassFailureKind.noSlot,
  'RD096' => PassFailureKind.testOff,
  'RD001' || 'RD006' => PassFailureKind.notAMember,
  _ => PassFailureKind.refused,
};
