/// The invite someone tapped Join on and hasn't got into yet, kept on the
/// phone (Sprint 13), so leaving for the mail app, or the app being closed
/// while they sign in, doesn't lose it.
abstract interface class PendingInviteStore {
  /// The code, or null when there is none.
  Future<String?> read();

  Future<void> write(String code);

  Future<void> clear();
}
