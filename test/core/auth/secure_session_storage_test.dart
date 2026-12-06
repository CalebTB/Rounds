// Sprint 14.5's "Done when": after updating from Sprint 14's build, a
// signed-in person stays signed in, and no session is left in the app's
// preferences. Also: a reinstall starts signed out, since the Keychain
// outlives deleting the app.
//
// The preferences are shared_preferences' own test values; the Keychain
// or Keystore is an in-memory fake. The phone's own storage is a phone step.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/secure_session_storage.dart';
import 'package:rounds/core/auth/secure_values.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/memory_secure_values.dart';

const _url = 'https://abcdefgh.supabase.co';
const _key = 'sb-abcdefgh-auth-token';
const _session = '{"access_token":"kept"}';

/// A Keychain that won't take a write, as a locked or broken one.
class _NoWrites extends MemorySecureValues {
  @override
  Future<void> write(String key, String value) async =>
      throw StateError('locked');
}

SecureSessionStorage _store(SecureValues values) =>
    SecureSessionStorage(supabaseUrl: _url, values: values);

Future<SharedPreferences> _prefs() => SharedPreferences.getInstance();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the session key is supabase_flutter\'s own, from the project URL', () {
    expect(SecureSessionStorage.sessionKeyFor(_url), _key);
    expect(_store(MemorySecureValues()).sessionKey, _key);
  });

  test('updating from Sprint 14 carries the session into secure storage and '
      'leaves none in the preferences', () async {
    SharedPreferences.setMockInitialValues({_key: _session});
    final secure = MemorySecureValues();
    final store = _store(secure);

    await store.initialize();

    expect(secure.kept[_key], _session);
    expect(await store.hasAccessToken(), isTrue);
    expect(await store.accessToken(), _session);
    final prefs = await _prefs();
    expect(prefs.containsKey(_key), isFalse);
    expect(prefs.getBool(SecureSessionStorage.firstRunKey), isTrue);
  });

  test('a session already in secure storage wins over the old one, and the '
      'old one still leaves the preferences', () async {
    SharedPreferences.setMockInitialValues({
      _key: _session,
      SecureSessionStorage.firstRunKey: true,
    });
    final secure = MemorySecureValues({_key: 'newer'});

    await _store(secure).initialize();

    expect(secure.kept[_key], 'newer');
    expect((await _prefs()).containsKey(_key), isFalse);
  });

  test('a reinstall deletes the session the Keychain kept', () async {
    SharedPreferences.setMockInitialValues({});
    final secure = MemorySecureValues({_key: _session});
    final store = _store(secure);

    await store.initialize();

    expect(secure.kept, isEmpty);
    expect(await store.hasAccessToken(), isFalse);
    expect(await store.accessToken(), isNull);
    final prefs = await _prefs();
    expect(prefs.getBool(SecureSessionStorage.firstRunKey), isTrue);
  });

  test('a normal start leaves the kept session alone', () async {
    SharedPreferences.setMockInitialValues({
      SecureSessionStorage.firstRunKey: true,
    });
    final secure = MemorySecureValues({_key: _session});
    final store = _store(secure);

    await store.initialize();

    expect(secure.kept[_key], _session);
    expect(await store.hasAccessToken(), isTrue);
  });

  test('a carry-over that fails keeps the old session in the preferences '
      'and the flag unset, so the next start tries again', () async {
    SharedPreferences.setMockInitialValues({_key: _session});

    await _store(_NoWrites()).initialize();

    final prefs = await _prefs();
    expect(prefs.getString(_key), _session);
    expect(prefs.getBool(SecureSessionStorage.firstRunKey), isNull);
  });

  test('persist, read and remove go to secure storage only', () async {
    SharedPreferences.setMockInitialValues({
      SecureSessionStorage.firstRunKey: true,
    });
    final secure = MemorySecureValues();
    final store = _store(secure);
    await store.initialize();
    expect(await store.hasAccessToken(), isFalse);

    await store.persistSession(_session);
    expect(secure.kept[_key], _session);
    expect(await store.hasAccessToken(), isTrue);
    expect(await store.accessToken(), _session);
    expect((await _prefs()).containsKey(_key), isFalse);

    await store.removePersistedSession();
    expect(secure.kept, isEmpty);
    expect(await store.hasAccessToken(), isFalse);
    expect(await store.accessToken(), isNull);
  });
}
