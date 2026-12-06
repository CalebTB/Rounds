import 'package:rounds/core/auth/apple_revoke.dart';

/// Revoking Apple's token, stood in for: it answers [outcome], `notApple`
/// by default, as for an email account. Each time it is asked it adds
/// 'apple_revoke' to [calls] when it shows Apple's sheet (any answer but
/// `notApple`), so a test can check it came before the deletion.
class FakeAppleRevoke implements AppleRevoke {
  FakeAppleRevoke({
    this.outcome = AppleRevokeOutcome.notApple,
    List<String>? calls,
  }) : calls = calls ?? [];

  AppleRevokeOutcome outcome;
  final List<String> calls;

  /// How many times it was asked, Apple account or not.
  int asks = 0;

  @override
  Future<AppleRevokeOutcome> revokeIfApple() async {
    asks++;
    if (outcome != AppleRevokeOutcome.notApple) calls.add('apple_revoke');
    return outcome;
  }
}
