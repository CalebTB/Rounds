/// Whether this phone has had its first open yet. Motion 1 · Launch →
/// Welcome plays on the first open only; every later cold start skips it
/// (the board: "Only plays on first launch").
///
/// Kept on the phone, so a reinstall plays it again. Read once, before
/// the app draws its first frame (`firstOpenProvider`), so the launch
/// knows at once which motion it is.
abstract interface class LaunchSeenStore {
  /// True on the phone's first open, and records it, so every later open
  /// is false. False too when the phone can't say: the launch never waits
  /// on it.
  Future<bool> takeFirstOpen();
}
