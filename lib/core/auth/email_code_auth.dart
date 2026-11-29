import 'package:supabase_flutter/supabase_flutter.dart';

import '../clock/clock.dart';
import 'code_sends.dart';
import 'email_address.dart';
import 'email_code_sign_in.dart';
import 'sign_in_errors.dart';
import 'sign_in_failure.dart';
import 'supabase_auth_base.dart';

/// The real sign-in, in every build (decision 11): a 6-digit code emailed
/// by Supabase Auth, and a password for Apple's reviewer alone (decision
/// 10).
class EmailCodeAuth extends SupabaseAuthBase implements EmailCodeSignIn {
  EmailCodeAuth(super.client, {required Clock clock, String reviewerEmail = ''})
    : _sends = CodeSends(clock),
      _reviewer = EmailAddress.tidy(reviewerEmail);

  final CodeSends _sends;

  /// Tidied; empty when the app config names no reviewer.
  final String _reviewer;

  @override
  Future<void> sendCode(String email) async {
    final address = EmailAddress.tidy(email);
    if (!EmailAddress.couldBe(address)) {
      throw const SignInFailure(SignInProblem.invalidEmail);
    }
    final wait = _sends.resendWait(address);
    if (wait != null) {
      throw SignInFailure(SignInProblem.resendTooSoon, wait: wait);
    }
    try {
      // Sprint 13 (decision 1): the link in the email. Pass
      // `emailRedirectTo:` the app's sign-in link here, and turn the link
      // back on in the email's template. `supabase_flutter` already opens
      // a session from a link the app is opened with (`detectSessionInUri`,
      // its `getSessionFromUrl`, which runs `exchangeCodeForSession` with
      // the PKCE verifier this call stores), so the code path is unchanged.
      await client.signInWithOtp(email: address, shouldCreateUser: true);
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
  bool usesPassword(String email) =>
      _reviewer.isNotEmpty && EmailAddress.tidy(email) == _reviewer;

  @override
  Future<void> signInWithPassword(String email, String password) async {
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
      );
    } catch (error) {
      throw SignInErrors.forPassword(error);
    }
  }
}
