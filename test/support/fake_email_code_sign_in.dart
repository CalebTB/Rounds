import 'dart:async';

import 'package:rounds/core/auth/email_address.dart';
import 'package:rounds/core/auth/email_code_sign_in.dart';
import 'package:rounds/core/auth/sign_in_failure.dart';

/// An [EmailCodeSignIn] the test drives. It records each call. While
/// [hold] is set each call waits on it; with [sendError], [checkError],
/// [passwordError] or [linkError] set, that call throws it. A check of [rightCode] calls
/// [onSignedIn], as Supabase emitting the sign-in would, before it
/// returns; any other code throws [wrongCodeFailure].
class FakeEmailCodeSignIn implements EmailCodeSignIn {
  FakeEmailCodeSignIn({this.reviewerEmail = '', this.onSignedIn});

  final String reviewerEmail;

  /// What a sign-in that works does, such as `FakeAuth.emit`.
  void Function()? onSignedIn;

  String rightCode = '482913';

  final sent = <String>[];

  /// The CAPTCHA token each send came with, in step with [sent].
  final sendTokens = <String?>[];
  final checked = <(String, String)>[];
  final passwords = <(String, String)>[];

  /// The CAPTCHA token each password sign-in came with, in step with
  /// [passwords].
  final passwordTokens = <String?>[];
  final links = <String>[];

  Completer<void>? hold;
  Object? sendError;
  Object? checkError;
  Object? passwordError;
  Object? linkError;

  Future<void> _wait() async {
    final waiting = hold;
    if (waiting != null) await waiting.future;
  }

  @override
  Future<void> sendCode(String email, {String? captchaToken}) async {
    sent.add(email);
    sendTokens.add(captchaToken);
    await _wait();
    final failure = sendError;
    if (failure != null) throw failure;
  }

  @override
  Future<void> verifyCode(String email, String code) async {
    checked.add((email, code));
    await _wait();
    final failure = checkError;
    if (failure != null) throw failure;
    if (code != rightCode) throw wrongCodeFailure;
    onSignedIn?.call();
  }

  /// What a code that isn't [rightCode] throws when no [checkError] is set.
  Object wrongCodeFailure = const SignInFailure(SignInProblem.wrongCode);

  /// Records [tokenHash]; throws [linkError] when set, or else signs in.
  @override
  Future<void> signInWithLink(String tokenHash) async {
    links.add(tokenHash);
    await _wait();
    final failure = linkError;
    if (failure != null) throw failure;
    onSignedIn?.call();
  }

  @override
  bool usesPassword(String email) =>
      reviewerEmail.isNotEmpty &&
      EmailAddress.tidy(email) == EmailAddress.tidy(reviewerEmail);

  @override
  Future<void> signInWithPassword(
    String email,
    String password, {
    String? captchaToken,
  }) async {
    passwords.add((email, password));
    passwordTokens.add(captchaToken);
    await _wait();
    final failure = passwordError;
    if (failure != null) throw failure;
    onSignedIn?.call();
  }
}
