import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'fake_postgrest.dart';

/// A Supabase Auth client that talks to [server], as the app's does: the
/// PKCE flow, with its verifier kept in memory. It never refreshes by
/// itself; a test refreshes when it means to.
GoTrueClient authClientFor(FakePostgrest server) => GoTrueClient(
  url: '${server.url}/auth/v1',
  autoRefreshToken: false,
  asyncStorage: _MemoryStorage(),
);

/// The path after `/auth/v1/` of a request to Supabase Auth: `otp`,
/// `verify`, `token` or `logout`.
String authPath(SeenRequest request) =>
    request.uri.path.replaceFirst('/auth/v1/', '');

/// An answer with Supabase Auth's error shape (API version 2024-01-01).
Answer authError(String code, {required int status}) => (
  status: status,
  body: {'code': code, 'message': ''},
);

/// The session Supabase Auth answers a sign-in or refresh with, for the
/// account [userId]. An [expired] one's access token ran out long ago.
Map<String, Object?> sessionFor(String userId, {bool expired = false}) => {
  'access_token': _accessToken(expired: expired),
  'token_type': 'bearer',
  'expires_in': 3600,
  'refresh_token': 'refresh-$userId',
  'user': {
    'id': userId,
    'aud': 'authenticated',
    'app_metadata': <String, Object?>{},
    'user_metadata': <String, Object?>{},
    'created_at': '2026-11-29T12:00:00Z',
  },
};

/// [sessionFor] as `supabase_flutter` keeps it on the phone between runs.
String storedSession(String userId, {bool expired = false}) =>
    jsonEncode(sessionFor(userId, expired: expired));

/// A token whose only claim is when it runs out: in 1970 when [expired],
/// else in 2100. Its signature is never checked on the phone.
String _accessToken({required bool expired}) {
  String part(Map<String, Object?> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  final exp = expired ? 1 : DateTime.utc(2100).millisecondsSinceEpoch ~/ 1000;
  return '${part({'alg': 'HS256'})}.${part({'exp': exp})}.signature';
}

class _MemoryStorage extends GotrueAsyncStorage {
  final _items = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _items[key];

  @override
  Future<void> setItem({required String key, required String value}) async =>
      _items[key] = value;

  @override
  Future<void> removeItem({required String key}) async => _items.remove(key);
}
