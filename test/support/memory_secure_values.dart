import 'package:rounds/core/auth/secure_values.dart';

/// [SecureValues] in memory: the phone's Keychain or Keystore for tests.
class MemorySecureValues implements SecureValues {
  MemorySecureValues([Map<String, String>? kept]) : kept = kept ?? {};

  /// Everything kept, by key.
  final Map<String, String> kept;

  @override
  Future<String?> read(String key) async => kept[key];

  @override
  Future<void> write(String key, String value) async => kept[key] = value;

  @override
  Future<void> delete(String key) async => kept.remove(key);
}
