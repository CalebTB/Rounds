import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'apple_identity.dart';
import 'apple_sign_in.dart';
import 'sign_in_errors.dart';
import 'sign_in_method.dart';

/// Sign in with Apple on Supabase Auth (Sprint 13): Apple's sheet signs a
/// token carrying the SHA-256 of a fresh random nonce, and Supabase checks
/// it against the nonce itself before it opens a session. The first time
/// makes the account; after that Apple's same token subject returns to it.
///
/// The session reaches the app through the auth client's changes, which
/// `EmailCodeAuth` already listens to on the same client.
class SupabaseAppleSignIn implements AppleSignIn {
  SupabaseAppleSignIn(
    this._client, {
    AppleIdentity apple = const PhoneAppleIdentity(),
    String Function()? rawNonce,
  }) : _apple = apple,
       _rawNonce = rawNonce ?? _randomNonce;

  final GoTrueClient _client;
  final AppleIdentity _apple;
  final String Function() _rawNonce;

  @override
  bool get available => SignInMethod.apple.isOfferedOn(defaultTargetPlatform);

  @override
  Future<bool> signIn() async {
    final raw = _rawNonce();
    final token = await _apple.identityToken(hashedNonce: hashOf(raw));
    if (token == null) return false;
    try {
      await _client.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: token,
        nonce: raw,
      );
    } catch (error) {
      throw SignInErrors.forIdToken(error);
    }
    return true;
  }

  /// What Apple is given: the nonce's SHA-256, in hex.
  static String hashOf(String rawNonce) =>
      sha256.convert(utf8.encode(rawNonce)).toString();

  static const _nonceLetters =
      '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';

  /// Long enough that no two sign-ins share one.
  static const _nonceLength = 32;

  static String _randomNonce() {
    final random = Random.secure();
    return String.fromCharCodes([
      for (var i = 0; i < _nonceLength; i++)
        _nonceLetters.codeUnitAt(random.nextInt(_nonceLetters.length)),
    ]);
  }
}
