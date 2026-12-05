import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme/timing.dart';
import 'sign_in_failure.dart';

/// Turns Supabase Auth's errors into [SignInFailure]s, by the error's
/// `code` and HTTP status alone, never its words.
///
/// Supabase names no wait in a structured way (no `Retry-After`, and the
/// client keeps no headers), so too many tries waits
/// `SignInTiming.tooManyTriesWait`, as decision 8 sets.
abstract final class SignInErrors {
  static const _invalidFormat = 'validation_failed';
  static const _invalidAddress = 'email_address_invalid';
  static const _codeExpiredOrWrong = 'otp_expired';
  static const _wrongCredentials = 'invalid_credentials';
  static const _tooManyEmails = 'over_email_send_rate_limit';
  static const _tooManyRequests = 'over_request_rate_limit';
  static const _tooManyStatus = '429';

  /// A failed send. A resend too soon is caught on the phone before it
  /// sends (`CodeSends.resendWait`), so Supabase's too-many-emails here is
  /// too many tries: a send from another phone or before the app restarted,
  /// or the project's hourly email limit.
  static SignInFailure forSend(Object error) {
    if (error is! AuthException) return const SignInFailure(SignInProblem.other);
    if (_isOffline(error)) return const SignInFailure(SignInProblem.offline);
    return switch (error.code) {
      _invalidFormat || _invalidAddress => const SignInFailure(
        SignInProblem.invalidEmail,
      ),
      _ when _isLimited(error) => _tooManyTries,
      _ => const SignInFailure(SignInProblem.other),
    };
  }

  /// A failed check of a code. [expired] is whether the last code sent to
  /// the address is past its life (`CodeSends.expired`): Supabase calls a
  /// wrong code and an expired one both `otp_expired`.
  static SignInFailure forCheck(Object error, {required bool expired}) {
    if (error is! AuthException) return const SignInFailure(SignInProblem.other);
    if (_isOffline(error)) return const SignInFailure(SignInProblem.offline);
    if (error.code == _codeExpiredOrWrong) {
      return SignInFailure(
        expired ? SignInProblem.expiredCode : SignInProblem.wrongCode,
      );
    }
    if (_isLimited(error)) return _tooManyTries;
    return const SignInFailure(SignInProblem.other);
  }

  /// A failed sign-in with the email's link. Supabase calls a link past
  /// its life, one already used and one whose code was used all
  /// `otp_expired`: each is expiredCode, as the person needs a fresh email
  /// whichever it was.
  static SignInFailure forLink(Object error) {
    if (error is! AuthException) return const SignInFailure(SignInProblem.other);
    if (_isOffline(error)) return const SignInFailure(SignInProblem.offline);
    if (error.code == _codeExpiredOrWrong) {
      return const SignInFailure(SignInProblem.expiredCode);
    }
    if (_isLimited(error)) return _tooManyTries;
    return const SignInFailure(SignInProblem.other);
  }

  /// A failed password sign-in, the reviewer's.
  static SignInFailure forPassword(Object error) {
    if (error is! AuthException) return const SignInFailure(SignInProblem.other);
    if (_isOffline(error)) return const SignInFailure(SignInProblem.offline);
    if (error.code == _wrongCredentials) {
      return const SignInFailure(SignInProblem.wrongPassword);
    }
    if (_isLimited(error)) return _tooManyTries;
    return const SignInFailure(SignInProblem.other);
  }

  /// A failed sign-in with another provider's token, Sign in with
  /// Apple's: offline when Supabase couldn't be reached, other otherwise.
  static SignInFailure forIdToken(Object error) {
    if (error is AuthException && _isOffline(error)) {
      return const SignInFailure(SignInProblem.offline);
    }
    return const SignInFailure(SignInProblem.other);
  }

  static const _tooManyTries = SignInFailure(
    SignInProblem.tooManyTries,
    wait: SignInTiming.tooManyTriesWait,
  );

  /// No answer at all: the request never reached Supabase. A server error
  /// (5xx) is retryable too, but it has a status.
  static bool _isOffline(AuthException error) =>
      error is AuthRetryableFetchException && error.statusCode == null;

  static bool _isLimited(AuthException error) =>
      error.code == _tooManyEmails ||
      error.code == _tooManyRequests ||
      error.statusCode == _tooManyStatus;
}
