import '../clock/clock.dart';
import '../theme/timing.dart';

/// When this phone last had a code sent to each address, by the [Clock].
///
/// Supabase gives a wrong code and an expired one the same error
/// (`otp_expired`), and a resend that came too soon the same one as too
/// many sends (`over_email_send_rate_limit`), with no wait it can be read
/// from but its words. So the phone tells them apart by its own record,
/// timed by decision 7. Kept in memory only: after the app restarts it
/// knows of no code.
class CodeSends {
  CodeSends(this._clock);

  final Clock _clock;
  final _sentAt = <String, DateTime>{};

  /// A code was just sent to [email].
  void sent(String email) => _sentAt[email] = _clock.now();

  /// How long until another code can be sent to [email], or null when it
  /// can be sent now.
  Duration? resendWait(String email) {
    final since = _sinceLast(email);
    if (since == null || since >= SignInTiming.resendAfter) return null;
    return SignInTiming.resendAfter - since;
  }

  /// Whether the last code sent to [email] is past its 10 minutes. A code
  /// the phone knows nothing of counts as expired: the fix, a new code,
  /// is the same either way.
  bool expired(String email) {
    final since = _sinceLast(email);
    return since == null || since >= SignInTiming.codeLasts;
  }

  Duration? _sinceLast(String email) {
    final at = _sentAt[email];
    return at == null ? null : _clock.now().difference(at);
  }
}
