/// Whether the phone has a connection: chat's offline banner and its
/// waiting messages (Sprint 9) read it. Only this knows the plugin, so
/// screens and tests never touch it.
///
/// It tells the radio's state, not whether the server answers: a request
/// can still fail while it says online, and each request handles that on
/// its own.
abstract interface class OnlineStatus {
  /// Whether the phone has a connection now.
  Future<bool> isOnline();

  /// Each time the phone goes online (true) or offline (false). Only a
  /// change is told, never the same value twice in a row.
  Stream<bool> get changes;
}
