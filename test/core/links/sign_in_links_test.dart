// The sign-in email's link (Sprint 13, decision 28): the app reads the token
// hash from its own scheme's auth link, and from the domain's /auth once
// the domain is set, and from nothing else.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/links/sign_in_links.dart';

String? hashIn(String link) => SignInLinks.tokenHashIn(Uri.parse(link));

void main() {
  test('the app\'s auth link gives its token hash', () {
    expect(
      hashIn('rounds://auth?token_hash=pkce_1a2b&type=email'),
      'pkce_1a2b',
    );
    expect(hashIn('rounds://auth/?token_hash=pkce_1a2b'), 'pkce_1a2b');
  });

  test('an auth link with no token hash, or an empty one, gives nothing', () {
    expect(hashIn('rounds://auth'), isNull);
    expect(hashIn('rounds://auth?token_hash=&type=email'), isNull);
    expect(hashIn('rounds://auth?token_hash=%20'), isNull);
    expect(hashIn('rounds://auth?code=abc'), isNull);
  });

  test('any other link gives nothing, a token hash in it or not', () {
    expect(hashIn('rounds://join/K7Q2XM?token_hash=abc'), isNull);
    expect(hashIn('other://auth?token_hash=abc'), isNull);
    expect(hashIn('https://example.com/auth?token_hash=abc'), isNull);
  });

  test(
    'on the domain, /auth gives its token hash and any other path nothing',
    () {
      final base = AppConfig.webBase;
      expect(hashIn('$base/auth?token_hash=pkce_1a2b&type=email'), 'pkce_1a2b');
      expect(hashIn('$base/auth/?token_hash=pkce_1a2b'), 'pkce_1a2b');
      expect(hashIn('$base/join/K7Q2XM?token_hash=abc'), isNull);
      expect(hashIn('$base/auth/more?token_hash=abc'), isNull);
    },
    skip: AppConfig.webBase.isEmpty
        ? 'Needs --dart-define=WEB_BASE=https://roundsapp.net'
        : false,
  );

  test('with no domain set, a web /auth link gives nothing', () {
    expect(hashIn('https://roundsapp.net/auth?token_hash=abc'), isNull);
  }, skip: AppConfig.webBase.isNotEmpty ? 'The domain is set' : false);
}
