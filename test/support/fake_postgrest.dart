import 'dart:convert';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// One request the app sent, as the server saw it.
class SeenRequest {
  SeenRequest(this.method, this.uri, this.headers, this.body);

  final String method;
  final Uri uri;
  final HttpHeaders headers;

  /// The JSON body, decoded, or null.
  final Object? body;

  /// The table or `rpc/<function>` after `/rest/v1/`.
  String get target => uri.path.replaceFirst('/rest/v1/', '');

  Map<String, String> get query => uri.queryParameters;

  String? header(String name) => headers.value(name);
}

/// What the fake server answers with: a status and a JSON body.
typedef Answer = ({int status, Object? body});

/// An answer with PostgREST's error shape, as a server function's
/// `raise exception using errcode = …` arrives.
Answer postgrestError(String code, {int status = 400, String message = ''}) => (
  status: status,
  body: {'code': code, 'message': message, 'details': null, 'hint': null},
);

/// A stand-in for Supabase's REST API on this computer, for testing a
/// repository's requests and how it reads the answers, with no database.
/// It stands in for Supabase Auth too (`fake_supabase_auth.dart`).
///
/// Each request is recorded in [seen] and answered by [answer], which
/// the test sets. Use it from plain `test`s only: a widget test blocks
/// real sockets.
class FakePostgrest {
  FakePostgrest._(this._server)
    : url = 'http://${_server.address.host}:${_server.port}' {
    _server.listen(_handle);
  }

  static Future<FakePostgrest> start() async =>
      FakePostgrest._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _server;
  final seen = <SeenRequest>[];

  /// Answers each request. Defaults to `201` with no body.
  Answer Function(SeenRequest request) answer = (_) =>
      (status: 201, body: null);

  /// Where the fake server listens. Supabase Auth's requests go to
  /// `$url/auth/v1`.
  final String url;

  late final SupabaseClient client = SupabaseClient(
    url,
    'test-publishable-key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );

  Future<void> _handle(HttpRequest request) async {
    final text = await utf8.decoder.bind(request).join();
    final seenNow = SeenRequest(
      request.method,
      request.uri,
      request.headers,
      text.isEmpty ? null : jsonDecode(text),
    );
    seen.add(seenNow);
    final reply = answer(seenNow);
    request.response.statusCode = reply.status;
    request.response.headers.contentType = ContentType.json;
    // As Supabase answers, so Supabase Auth's client reads an error's
    // `code` from the body.
    request.response.headers.set('x-supabase-api-version', '2024-01-01');
    if (reply.body != null) request.response.write(jsonEncode(reply.body));
    await request.response.close();
  }

  bool _offline = false;

  /// Stops answering, as a phone with no connection finds: every request
  /// fails to connect.
  Future<void> goOffline() async {
    if (_offline) return;
    _offline = true;
    await _server.close(force: true);
  }

  Future<void> stop() async {
    await goOffline();
    await client.dispose();
  }
}
