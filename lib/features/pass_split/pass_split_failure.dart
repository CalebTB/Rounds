/// Why something about splitting what Rounds+ cost didn't work.
enum PassSplitFailureKind {
  /// No such charge of the caller's, or nobody signed in (RD106, RD001,
  /// RD006).
  notFound,

  /// It can't be split now: refunded, or its period is over (RD107).
  closed,

  /// It is split already, here or on another phone (RD108).
  alreadySplit,

  /// There is no split to undo (RD109).
  notSplit,

  /// Someone has paid their share, so the split stays (RD034).
  sharePaid,

  /// Someone in it has left the group (RD023).
  memberGone,

  /// No answer from the server.
  offline,

  /// The server refused for any other reason, or its answer can't be read.
  refused,
}

/// A call about splitting what Rounds+ cost that didn't work.
class PassSplitFailure implements Exception {
  const PassSplitFailure(this.kind);

  final PassSplitFailureKind kind;

  @override
  String toString() => 'PassSplitFailure(${kind.name})';
}

/// The failure a server error code means: the SQLSTATE the server raised,
/// as plus-3's migrations list them. Only the code is read, never the
/// message.
PassSplitFailureKind passSplitFailureKindForCode(String? code) =>
    switch (code) {
      'RD001' || 'RD006' || 'RD106' => PassSplitFailureKind.notFound,
      'RD107' => PassSplitFailureKind.closed,
      'RD108' => PassSplitFailureKind.alreadySplit,
      'RD109' => PassSplitFailureKind.notSplit,
      'RD034' => PassSplitFailureKind.sharePaid,
      'RD023' => PassSplitFailureKind.memberGone,
      _ => PassSplitFailureKind.refused,
    };
