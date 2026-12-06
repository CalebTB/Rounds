import 'dart:async';

import 'package:rounds/core/auth/apple_identity.dart';
import 'package:rounds/core/auth/apple_sign_in.dart';

/// An [AppleSignIn] the test drives. It counts each sign-in. With
/// [cancels] the person closes Apple's sheet; with [error] set it throws
/// it; otherwise it calls [onSignedIn], as Supabase emitting the sign-in
/// would, and returns true. While [hold] is set each sign-in waits on it.
class FakeAppleSignIn implements AppleSignIn {
  FakeAppleSignIn({this.available = true, this.onSignedIn});

  @override
  final bool available;

  /// What a sign-in that works does, such as `FakeAuth.emit`.
  void Function()? onSignedIn;

  int tries = 0;
  bool cancels = false;
  Object? error;
  Completer<void>? hold;

  @override
  Future<bool> signIn() async {
    tries++;
    await hold?.future;
    if (cancels) return false;
    final failure = error;
    if (failure != null) throw failure;
    onSignedIn?.call();
    return true;
  }
}

/// Apple's sheet, stood in for: it records the hashed nonce it was given
/// and answers [token], or null as a closed sheet does; with [error] set
/// it throws it.
class FakeAppleIdentity implements AppleIdentity {
  String? token = 'apple-identity-token';
  Object? error;
  final hashedNonces = <String>[];

  @override
  Future<String?> identityToken({required String hashedNonce}) async {
    hashedNonces.add(hashedNonce);
    final failure = error;
    if (failure != null) throw failure;
    return token;
  }

  /// What [authorizationCode] answers: null as a closed sheet does.
  String? code = 'apple-authorization-code';

  /// How many times Apple's sheet was shown for a code.
  int codeAsks = 0;

  @override
  Future<String?> authorizationCode() async {
    codeAsks++;
    final failure = error;
    if (failure != null) throw failure;
    return code;
  }
}
