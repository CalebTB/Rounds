import 'package:rounds/core/auth/captcha_tokens.dart';

/// A [CaptchaTokens] that hands out a new token each time it is asked:
/// `token-1`, `token-2` and so on, so a test can tell one send's from the
/// next's. [asked] counts the asks.
class FakeCaptchaTokens implements CaptchaTokens {
  int asked = 0;

  @override
  Future<String?> next() async => 'token-${++asked}';
}
