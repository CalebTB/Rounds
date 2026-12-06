import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'secure_values.dart';

/// [SecureValues] in the iPhone's Keychain and Android's Keystore-backed
/// storage, through `flutter_secure_storage` (Sprint 14.5).
///
/// On iPhone the items open after the first unlock since the phone
/// started (`first_unlock`), so a push that wakes the app in the
/// background while the phone is locked can still read the session.
/// Android uses the package's default secure storage.
class KeychainSecureValues implements SecureValues {
  const KeychainSecureValues();

  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}
