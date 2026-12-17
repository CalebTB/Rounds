import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../theme/theme.dart';
import 'captcha_tokens.dart';
import 'turnstile_captcha_tokens.dart';

/// The token source for [siteKey]: Turnstile when one is set, or none when
/// it is empty, so a build without one signs in as before.
CaptchaTokens captchaTokensFor(String siteKey) => siteKey.isEmpty
    ? const NoCaptchaTokens()
    : TurnstileCaptchaTokens(
        siteKey: siteKey,
        giveUpAfter: CaptchaTiming.giveUpAfter,
        tries: CaptchaTiming.tries,
        pageAddress: AppConfig.webBase,
      );

/// What the sign-in screens' state asks for a token before each send.
final captchaTokensProvider = Provider<CaptchaTokens>(
  (ref) => captchaTokensFor(AppConfig.turnstileSiteKey),
);
