import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'sign_in_failure.dart';

/// Apple's own sign-in sheet, behind an interface so tests can stand in
/// for it.
abstract interface class AppleIdentity {
  /// Shows Apple's sheet, asking for the person's email and name, and
  /// returns the identity token Apple signs, carrying [hashedNonce].
  ///
  /// Returns null when the person closed the sheet. Throws a
  /// `SignInFailure` (other) when Apple couldn't sign them in.
  Future<String?> identityToken({required String hashedNonce});

  /// Shows Apple's sheet again, asking for nothing, and returns the
  /// one-time authorization code Apple gives, which the server trades for
  /// the token it revokes when the account is deleted.
  ///
  /// Returns null when the person closed the sheet. Throws a
  /// `SignInFailure` (other) when Apple couldn't sign them in.
  Future<String?> authorizationCode();
}

/// The phone's own Sign in with Apple sheet (`sign_in_with_apple`).
class PhoneAppleIdentity implements AppleIdentity {
  const PhoneAppleIdentity();

  @override
  Future<String?> identityToken({required String hashedNonce}) async {
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: hashedNonce,
      );
      final token = credential.identityToken;
      if (token == null) throw const SignInFailure(SignInProblem.other);
      return token;
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) return null;
      throw const SignInFailure(SignInProblem.other);
    } on SignInWithAppleException {
      throw const SignInFailure(SignInProblem.other);
    }
  }

  @override
  Future<String?> authorizationCode() async {
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [],
      );
      return credential.authorizationCode;
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) return null;
      throw const SignInFailure(SignInProblem.other);
    } on SignInWithAppleException {
      throw const SignInFailure(SignInProblem.other);
    }
  }
}
