/// The phone's own mail app, for Check your email's Open mail app
/// (MvpCode; Sprint 4, decision 9).
///
/// Screens open it through this and never through a package or a channel,
/// so a test puts a fake in its place and reads whether it was asked.
abstract interface class MailAppOpener {
  /// Opens the phone's mail app at its inbox. True when it opened; false
  /// when the phone has none it can open, and the screen says so.
  Future<bool> open();
}
