// Where the sign-in's CAPTCHA tokens come from (Sprint 14.5): none with
// no site key, and from an invisible Turnstile challenge with one, a fresh
// challenge for every token, given up on when it fails or takes too long.
import 'dart:async';

import 'package:cloudflare_turnstile/cloudflare_turnstile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/captcha_tokens.dart';
import 'package:rounds/core/auth/captcha_tokens_provider.dart';
import 'package:rounds/core/auth/turnstile_captcha_tokens.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/theme/timing.dart';

/// One invisible challenge, answering with whatever [answer] does.
class FakeChallenge {
  FakeChallenge(this.answer, this.onTimeout);

  final Future<String?> Function() answer;
  final void Function() onTimeout;
  bool closed = false;

  TurnstileChallenge get open =>
      (token: answer, close: () async => closed = true);
}

void main() {
  group('with no site key', () {
    test('the app config names none in tests and local builds', () {
      expect(AppConfig.turnstileSiteKey, isEmpty);
    });

    test('the app uses no token at all', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final tokens = container.read(captchaTokensProvider);

      expect(tokens, isA<NoCaptchaTokens>());
      expect(await tokens.next(), isNull);
    });
  });

  test('with a site key the tokens come from Turnstile', () {
    final tokens = captchaTokensFor('1x00000000000000000000BB');

    expect(tokens, isA<TurnstileCaptchaTokens>());
    expect(
      (tokens as TurnstileCaptchaTokens).giveUpAfter,
      LoadingTiming.giveUpAfter,
    );
  });

  group('TurnstileCaptchaTokens', () {
    late List<FakeChallenge> opened;
    late Future<String?> Function(FakeChallenge challenge) answer;

    TurnstileCaptchaTokens tokens({
      Duration giveUpAfter = const Duration(seconds: 1),
    }) => TurnstileCaptchaTokens(
      siteKey: 'site-key',
      giveUpAfter: giveUpAfter,
      open: (siteKey, onTimeout) {
        expect(siteKey, 'site-key');
        late final FakeChallenge challenge;
        challenge = FakeChallenge(() => answer(challenge), onTimeout);
        opened.add(challenge);
        return challenge.open;
      },
    );

    setUp(() {
      opened = [];
      answer = (challenge) async => 'token-${opened.length}';
    });

    test(
      'opens a fresh challenge for each token, and closes it after',
      () async {
        final source = tokens();

        expect(await source.next(), 'token-1');
        expect(await source.next(), 'token-2');
        expect(opened, hasLength(2));
        expect(opened.every((challenge) => challenge.closed), isTrue);
      },
    );

    test('a challenge that fails gives none', () async {
      answer = (challenge) async => throw const TurnstileException('failed');

      expect(await tokens().next(), isNull);
      expect(opened.single.closed, isTrue);
    });

    test("a script that doesn't load gives none", () async {
      answer = (challenge) {
        challenge.onTimeout();
        return Completer<String?>().future;
      };

      expect(await tokens().next(), isNull);
      expect(opened.single.closed, isTrue);
    });

    test('a challenge that never answers is given up on', () async {
      answer = (challenge) => Completer<String?>().future;

      final token = await tokens(
        giveUpAfter: const Duration(milliseconds: 10),
      ).next();
      expect(token, isNull);
      expect(opened.single.closed, isTrue);
    });

    test('no webview to open gives none', () async {
      final source = TurnstileCaptchaTokens(
        siteKey: 'site-key',
        giveUpAfter: const Duration(seconds: 1),
        open: (_, _) => throw UnsupportedError('no webview'),
      );

      expect(await source.next(), isNull);
    });
  });
}
