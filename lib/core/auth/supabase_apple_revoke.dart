import 'package:supabase_flutter/supabase_flutter.dart';

import 'apple_identity.dart';
import 'apple_revoke.dart';

/// Revokes Apple's token through the `apple-revoke` edge function: Apple's
/// sheet gives a one-time authorization code, which the function trades
/// for the token and revokes with Apple. The functions client sends the
/// caller's session with it.
class SupabaseAppleRevoke implements AppleRevoke {
  SupabaseAppleRevoke({
    required User? Function() currentUser,
    required FunctionsClient functions,
    AppleIdentity apple = const PhoneAppleIdentity(),
  }) : _currentUser = currentUser,
       _functions = functions,
       _apple = apple;

  final User? Function() _currentUser;
  final FunctionsClient _functions;
  final AppleIdentity _apple;

  static const _function = 'apple-revoke';

  @override
  Future<AppleRevokeOutcome> revokeIfApple() async {
    if (!signedInWithApple(_currentUser())) return AppleRevokeOutcome.notApple;
    final String? code;
    try {
      code = await _apple.authorizationCode();
    } catch (_) {
      return AppleRevokeOutcome.failed;
    }
    if (code == null) return AppleRevokeOutcome.cancelled;
    try {
      final response = await _functions.invoke(
        _function,
        body: {'authorization_code': code},
      );
      return outcomeOf(response.status);
    } on FunctionException catch (error) {
      return outcomeOf(error.status);
    } catch (_) {
      return AppleRevokeOutcome.failed;
    }
  }

  /// Whether [user] has Apple among the ways they sign in.
  static bool signedInWithApple(User? user) {
    if (user == null) return false;
    final providers = user.appMetadata['providers'];
    if (providers is List && providers.contains('apple')) return true;
    return user.identities?.any((i) => i.provider == 'apple') ?? false;
  }

  /// What the function's [status] means: 204 is revoked. Anything else is
  /// a failure: 400 bad_request, 401 not_signed_in, 409 not_apple, 503
  /// not_configured, 502 apple_refused, or no answer at all (0).
  static AppleRevokeOutcome outcomeOf(int status) =>
      status == 204 ? AppleRevokeOutcome.revoked : AppleRevokeOutcome.failed;
}
