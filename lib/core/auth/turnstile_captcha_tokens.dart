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
/// so every token is fresh and used once. A challenge that fails opens
/// another, up to [tries] in all, and [giveUpAfter] covers every try
/// together: then [next] gives null.
class TurnstileCaptchaTokens implements CaptchaTokens {
  TurnstileCaptchaTokens({
    required this.siteKey,
    required this.giveUpAfter,
    this.tries = 1,
    String pageAddress = '',
    OpenTurnstile? open,
  }) : _open = open ?? _invisible(pageAddress);

  /// From `AppConfig.turnstileSiteKey`. Public: the secret stays with
  /// Supabase Auth.
  final String siteKey;

  final Duration giveUpAfter;

  /// How many challenges one token may take, a failed one opening the next.
  final int tries;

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
    TurnstileChallenge? current;
    var givenUp = false;

    Future<String?> everyTry() async {
      for (var tried = 0; tried < tries && !givenUp; tried++) {
        final token = await _once((challenge) => current = challenge);
        if (token != null) return token;
      }
      return null;
    }

    try {
      return await everyTry().timeout(giveUpAfter, onTimeout: () => null);
    } finally {
      givenUp = true;
      current?.close().ignore();
    }
  }

  /// One challenge: its token, or null when it fails. [track] is told of
  /// the challenge while it is open, so a [next] that gives up can close
  /// it.
  Future<String?> _once(void Function(TurnstileChallenge?) track) async {
    TurnstileChallenge? challenge;
    final scriptGaveUp = Completer<String?>();
    try {
      challenge = _open(siteKey, () {
        if (!scriptGaveUp.isCompleted) scriptGaveUp.complete(null);
      });
      track(challenge);
      final token = await Future.any([challenge.token(), scriptGaveUp.future]);
      return (token == null || token.isEmpty) ? null : token;
    } on Object {
      // No webview, no network, or a challenge error.
      return null;
    } finally {
      track(null);
      challenge?.close().ignore();
    }
  }
}
