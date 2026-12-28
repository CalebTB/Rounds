/// What the server says of a purchase it was handed.
enum NoticeAnswer {
  /// It has the purchase now, or already had newer word of the same one:
  /// Apple's own notice can get there first.
  held(serverHasIt: true),

  /// It has the purchase and the group's pass stays as it was: the buyer
  /// has left the group, or the group is gone.
  noted(serverHasIt: true),

  /// It can't place the purchase, as one bought against another server:
  /// nothing is written.
  notPlaced(serverHasIt: false),

  /// It won't take it, now or later: Apple didn't sign it, or it is
  /// another app's.
  refused(serverHasIt: false),

  /// No answer, or the server couldn't write it down. Worth sending again.
  unreached(serverHasIt: false);

  const NoticeAnswer({required this.serverHasIt});

  /// Whether the purchase is safe with the server, so Apple can be told it
  /// is finished.
  final bool serverHasIt;
}

/// Hands the server what Apple signed (plus-1): the server believes Apple's
/// signature, never the phone, so this is the only way a purchase on this
/// phone turns Rounds+ on.
abstract interface class AppleNotices {
  /// Sends one purchase as Apple signed it. Never throws, and always
  /// answers in the end. Sending the same one twice is safe.
  Future<NoticeAnswer> send(String signedTransaction);
}
