/// Why sending a code, checking it or the reviewer's password didn't work,
/// in words a screen can say.
enum SignInProblem {
  /// The address can't be an email address, or Supabase says so
  /// (`validation_failed`, `email_address_invalid`). Sending only.
  invalidEmail,

  /// Supabase is limiting this phone or this address
  /// (`over_request_rate_limit`, `over_email_send_rate_limit`, or a 429
  /// with no code). Comes with a [SignInFailure.wait].
  tooManyTries,

  /// A new code was asked for less than `SignInTiming.resendAfter` after
  /// the last one to the same address (decision 7). Comes with a
  /// [SignInFailure.wait]: the rest of that minute. Sending only.
  resendTooSoon,

  /// The code isn't the one last sent. Checking only.
  wrongCode,

  /// The code was sent more than `SignInTiming.codeLasts` ago. Checking
  /// only.
  expiredCode,

  /// The reviewer's password isn't right (`invalid_credentials`).
  wrongPassword,

  /// No answer from Supabase: no connection, most likely.
  offline,

  /// Anything else: Supabase refused for another reason (sign-ups off, an
  /// address outside the project team while the built-in sender is used)
  /// or failed.
  other,
}

/// A send, check or password sign-in that didn't work.
class SignInFailure implements Exception {
  const SignInFailure(this.problem, {this.wait})
    : assert(
        (wait != null) ==
            (problem == SignInProblem.tooManyTries ||
                problem == SignInProblem.resendTooSoon),
        'Only tooManyTries and resendTooSoon wait, and they always do.',
      );

  final SignInProblem problem;

  /// How long until trying again can work, for [SignInProblem.tooManyTries]
  /// and [SignInProblem.resendTooSoon]; null for the rest.
  final Duration? wait;

  @override
  String toString() => wait == null
      ? 'SignInFailure(${problem.name})'
      : 'SignInFailure(${problem.name}, wait: $wait)';

  @override
  bool operator ==(Object other) =>
      other is SignInFailure && other.problem == problem && other.wait == wait;

  @override
  int get hashCode => Object.hash(problem, wait);
}
