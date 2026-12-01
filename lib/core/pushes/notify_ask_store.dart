/// Whether this phone has shown Allow notifications (MvpNotify) yet. It
/// shows once per phone: at the end of setup, or at the next open for
/// someone set up before Sprint 6 (Sprint 6, decision 5).
///
/// Kept on the phone through `shared_preferences`, like the phone's own
/// permission, which a reinstall resets too.
abstract interface class NotifyAskStore {
  /// Whether Allow notifications has been answered on this phone, with
  /// Turn on or Not now.
  Future<bool> asked();

  /// Records that it was answered, so it doesn't show again.
  Future<void> markAsked();
}
