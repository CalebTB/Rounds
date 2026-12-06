/// A few short secrets kept in the phone's own protected storage: the
/// Keychain on iPhone, the Keystore on Android.
///
/// Behind this so the session store can be tested with an in-memory fake
/// instead of the platform channel, and so the storage can change.
abstract interface class SecureValues {
  /// The value kept under [key], or null.
  Future<String?> read(String key);

  /// Keeps [value] under [key], replacing what was there.
  Future<void> write(String key, String value);

  /// Forgets what is kept under [key]. Nothing kept is fine.
  Future<void> delete(String key);
}
