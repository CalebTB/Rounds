import 'package:supabase_flutter/supabase_flutter.dart';

import '../clock/clock.dart';
import '../config/app_config.dart';
import 'code_sends.dart';
import 'email_address.dart';
import 'email_code_sign_in.dart';
import 'sign_in_errors.dart';
import 'sign_in_failure.dart';
import 'supabase_auth_base.dart';

/// The real sign-in, in every build (decision 11): one email from Supabase
/// Auth with a link and a 6-digit code, either of which signs in, and a
/// password for Apple's reviewer alone (decision 10).
class EmailCodeAuth extends SupabaseAuthBase implements EmailCodeSignIn {
  EmailCodeAuth(super.client, {required Clock clock, String reviewerEmail = ''})
    : _sends = CodeSends(clock),
      _reviewer = EmailAddress.tidy(reviewerEmail);

  final CodeSends _sends;

  /// Tidied; empty when the app config names no reviewer.
  final String _reviewer;

  @override
  Future<void> sendCode(String email, {String? captchaToken}) async {
    final address = EmailAddress.tidy(email);
    if (!EmailAddress.couldBe(address)) {
      throw const SignInFailure(SignInProblem.invalidEmail);
    }
    final wait = _sends.resendWait(address);
    if (wait != null) {
      throw SignInFailure(SignInProblem.resendTooSoon, wait: wait);
    }
    try {
      // One email carries a link and the code (decision 1). The template
      // links straight to [AppConfig.emailRedirect] with the token hash
      // (decision 28); the app reads it and calls [signInWithLink].
      await client.signInWithOtp(
        email: address,
        shouldCreateUser: true,
        emailRedirectTo: AppConfig.emailRedirect,
        captchaToken: captchaToken,
      );
    } catch (error) {
      throw SignInErrors.forSend(error);
    }
    _sends.sent(address);
  }

  @override
  Future<void> verifyCode(String email, String code) async {
    final address = EmailAddress.tidy(email);
    try {
      await client.verifyOTP(
        type: OtpType.email,
        email: address,
        token: code.trim(),
      );
    } catch (error) {
      throw SignInErrors.forCheck(error, expired: _sends.expired(address));
    }
  }

  @override
  Future<void> signInWithLink(String tokenHash) async {
    try {
      await client.verifyOTP(type: OtpType.email, tokenHash: tokenHash);
    } catch (error) {
      throw SignInErrors.forLink(error);
    }
  }

  @override
  bool usesPassword(String email) =>
      _reviewer.isNotEmpty && EmailAddress.tidy(email) == _reviewer;

  @override
  Future<void> signInWithPassword(
    String email,
    String password, {
    String? captchaToken,
  }) async {
    if (!usesPassword(email)) {
      throw ArgumentError.value(
        email,
        'email',
        'Only the reviewer signs in with a password',
      );
    }
    try {
      await client.signInWithPassword(
        email: EmailAddress.tidy(email),
        password: password,
        captchaToken: captchaToken,
      );
    } catch (error) {
      throw SignInErrors.forPassword(error);
    }
  }
}
