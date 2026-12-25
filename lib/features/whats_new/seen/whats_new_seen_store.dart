/// Where the phone keeps the last release whose What's new it has shown,
/// as its whole version (`1.6.0`): per phone, not per account, beside the
/// first open's yes or no, so a reinstall forgets it (whats-new-1,
/// Builds 1 and Decided 4).
abstract interface class WhatsNewSeenStore {
  /// The version remembered, or null when none is. Throws when the phone
  /// can't say, and the start then shows nothing.
  Future<String?> read();

  /// Remembers [version] as seen.
  Future<void> write(String version);
}

/// A [WhatsNewSeenStore] held in memory only: what an app started without
/// `main.dart`, as every test is, keeps.
class MemoryWhatsNewSeenStore implements WhatsNewSeenStore {
  MemoryWhatsNewSeenStore([this.version]);

  /// The version remembered, if any.
  String? version;

  @override
  Future<String?> read() async => version;

  @override
  Future<void> write(String version) async => this.version = version;
}
