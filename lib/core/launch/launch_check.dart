/// Where the launch's checks stand (Sprint 15). At launch the app checks
/// the connection, then the version, then sign-in (screen build notes,
/// final pass). The router reads this before it reads sign-in.
enum LaunchCheck {
  /// Online, with the server's oldest supported version still on its way.
  /// The router lands as it would; the launch cover waits for the answer.
  checking,

  /// Offline at start with no plans saved on the phone: No connection
  /// (MvpSysOffline).
  noConnection,

  /// This build is older than the oldest version the server supports:
  /// Update required (MvpSysUpdate), which can't be closed.
  updateRequired,

  /// Nothing stops the start: the router goes on to sign-in.
  clear,
}
