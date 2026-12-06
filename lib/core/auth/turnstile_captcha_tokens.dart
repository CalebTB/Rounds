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
    OpenTurnstile? open,
  }) : _open = open ?? _invisible;

  /// From `AppConfig.turnstileSiteKey`. Public: the secret stays with
  /// Supabase Auth.
  final String siteKey;

  final Duration giveUpAfter;

  final OpenTurnstile _open;

  static TurnstileChallenge _invisible(
    String siteKey,
    void Function() onTimeout,
  ) {
    final turnstile = CloudflareTurnstile.invisible(
      siteKey: siteKey,
      onTimeout: onTimeout,
    );
    return (token: turnstile.getToken, close: turnstile.dispose);
  }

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
