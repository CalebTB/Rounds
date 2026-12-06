import 'dart:async';

import 'package:cloudflare_turnstile/cloudflare_turnstile.dart';

import 'captcha_tokens.dart';

/// One open challenge: what its token is, once it answers, and closing it.
typedef TurnstileChallenge = ({
  Future<String?> Function() token,
  Future<void> Function() close,
});

/// Opens one invisible Turnstile challenge for a site key. Its
/// `onTimeout` is called when the challenge's script doesn't load in time.
typedef OpenTurnstile =
    TurnstileChallenge Function(String siteKey, void Function() onTimeout);

/// Tokens from Cloudflare Turnstile, in its invisible mode: a webview off
/// screen, so nothing new shows (Sprint 14.5).
///
/// Each [next] opens a challenge of its own and closes it once it answers,
/// so every token is fresh and used once. A challenge that fails, or
/// hasn't answered after [giveUpAfter], gives null.
class TurnstileCaptchaTokens implements CaptchaTokens {
  TurnstileCaptchaTokens({
    required this.siteKey,
    required this.giveUpAfter,
    String pageAddress = '',
    OpenTurnstile? open,
  }) : _open = open ?? _invisible(pageAddress);

  /// From `AppConfig.turnstileSiteKey`. Public: the secret stays with
  /// Supabase Auth.
  final String siteKey;

  final Duration giveUpAfter;

  final OpenTurnstile _open;

  /// Opens challenges on a page at [pageAddress], `AppConfig.webBase`, so
  /// the Turnstile widget's hostname list names Rounds' own domain and not
  /// `localhost`, which any app could load. Empty (a dev build with no
  /// domain) keeps the package's `http://localhost`.
  static OpenTurnstile _invisible(String pageAddress) => (siteKey, onTimeout) {
    final turnstile = pageAddress.isEmpty
        ? CloudflareTurnstile.invisible(siteKey: siteKey, onTimeout: onTimeout)
        : CloudflareTurnstile.invisible(
            siteKey: siteKey,
            baseUrl: pageAddress,
            onTimeout: onTimeout,
          );
    return (token: turnstile.getToken, close: turnstile.dispose);
  };

  @override
  Future<String?> next() async {
    TurnstileChallenge? challenge;
    final scriptGaveUp = Completer<String?>();
    try {
      challenge = _open(siteKey, () {
        if (!scriptGaveUp.isCompleted) scriptGaveUp.complete(null);
      });
      final token = await Future.any([
        challenge.token(),
        scriptGaveUp.future,
      ]).timeout(giveUpAfter, onTimeout: () => null);
      return (token == null || token.isEmpty) ? null : token;
    } on Object {
      // No webview, no network, or a challenge error: send without one.
      return null;
    } finally {
      challenge?.close().ignore();
    }
  }
}
