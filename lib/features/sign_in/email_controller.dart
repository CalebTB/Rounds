import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/auth/captcha_tokens_provider.dart';
import '../../core/auth/email_address.dart';
import '../../core/auth/email_code_sign_in.dart';
import '../../core/auth/sign_in_failure.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/theme/theme.dart';
import 'code_sent.dart';
import 'email_form.dart';
import 'sign_in_kind.dart';

/// The Sign in and Log in screen's state, and what its main button does
/// through `EmailCodeSignIn`.
///
/// Send link checks the address's shape first, as Supabase takes some that
/// can't be one, then sends a code and hands the screen the [CodeSent] for
/// Check your email. For Apple's reviewer's address it moves to the
/// password step instead (decision 10), and then Sign in signs in; the
/// sign-in reaches the router by itself.
class EmailController extends Notifier<EmailForm> {
  EmailController(this.kind);

  /// Sign in and Log in each keep their own.
  final SignInKind kind;

  EmailCodeSignIn get _signIn => ref.read(emailCodeSignInProvider);

  DateTime get _now => ref.read(clockProvider).now();

  @override
  EmailForm build() => const EmailForm();

  /// A fixed address loses its error as it is fixed (Motion 15), and an
  /// address that isn't the reviewer's any more goes back to sending a
  /// code.
  void emailChanged(String typed) {
    var next = state.withEmail(typed);
    final address = EmailAddress.tidy(typed);
    if (next.step == EmailStep.password && !_signIn.usesPassword(address)) {
      next = next.toCode();
    }
    if (next.problem == EmailProblem.invalidEmail &&
        EmailAddress.couldBe(address)) {
      next = next.withoutProblem();
    }
    state = next;
  }

  void passwordChanged(String typed) => state = state.withPassword(typed);

  /// What the main button, or the keyboard's own key, does. Returns what
  /// the screen must do next, or null when the screen already shows it:
  /// an error under a field, the wait, the password step, or nothing to
  /// send.
  Future<EmailOutcome?> submit() async {
    if (state.working || _waiting || !state.canSend) return null;
    final address = EmailAddress.tidy(state.email);
    if (!EmailAddress.couldBe(address)) {
      state = state.refused(EmailProblem.invalidEmail);
      return null;
    }
    if (state.step == EmailStep.password) return _signInWithPassword(address);
    if (_signIn.usesPassword(address)) {
      state = state.toPassword();
      return null;
    }
    return _send(address);
  }

  bool get _waiting {
    final until = state.waitUntil;
    return until != null && _now.isBefore(until);
  }

  Future<EmailOutcome?> _send(String address) async {
    final signIn = _signIn;
    state = state.startedWork();
    // A fresh token for each send: one is spent by the send it goes with.
    final token = await ref.read(captchaTokensProvider).next();
    if (!ref.mounted) return null;
    try {
      await signIn
          .sendCode(address, captchaToken: token)
          .timeout(LoadingTiming.giveUpAfter);
    } on SignInFailure catch (failure) {
      if (!ref.mounted) return null;
      switch (failure.problem) {
        case SignInProblem.invalidEmail:
          state = state.refused(EmailProblem.invalidEmail);
          return null;
        case SignInProblem.tooManyTries:
          state = state.limitedUntil(_now.add(failure.wait!));
          return null;
        case SignInProblem.resendTooSoon:
          // A code went to this address under a minute ago, and is still
          // good: carry on to it, its wait counted from when it went.
          state = state.idle();
          final sentAgo = SignInTiming.resendAfter - failure.wait!;
          return CodeOnItsWay(
            CodeSent(email: address, at: _now.subtract(sentAgo)),
          );
        case SignInProblem.wrongCode ||
            SignInProblem.expiredCode ||
            SignInProblem.wrongPassword ||
            SignInProblem.offline ||
            SignInProblem.other:
          return _unreached(EmailStep.code);
      }
    } on Exception {
      // Out of reach, or given up on: TimeoutException is one too.
      return _unreached(EmailStep.code);
    }
    if (!ref.mounted) return null;
    state = state.idle();
    return CodeOnItsWay(CodeSent(email: address, at: _now));
  }

  /// Signs the reviewer in. Once it works the button keeps working until
  /// the router has moved on.
  Future<EmailOutcome?> _signInWithPassword(String address) async {
    final signIn = _signIn;
    state = state.startedWork();
    final token = await ref.read(captchaTokensProvider).next();
    if (!ref.mounted) return null;
    try {
      await signIn
          .signInWithPassword(address, state.password, captchaToken: token)
          .timeout(LoadingTiming.giveUpAfter);
    } on SignInFailure catch (failure) {
      if (!ref.mounted) return null;
      switch (failure.problem) {
        case SignInProblem.wrongPassword:
          state = state.refused(EmailProblem.wrongPassword);
          return null;
        case SignInProblem.tooManyTries:
          state = state.limitedUntil(_now.add(failure.wait!));
          return null;
        case SignInProblem.invalidEmail ||
            SignInProblem.resendTooSoon ||
            SignInProblem.wrongCode ||
            SignInProblem.expiredCode ||
            SignInProblem.offline ||
            SignInProblem.other:
          return _unreached(EmailStep.password);
      }
    } on Exception {
      return _unreached(EmailStep.password);
    }
    return null;
  }

  EmailOutcome? _unreached(EmailStep step) {
    if (!ref.mounted) return null;
    state = state.idle();
    return EmailUnreached(step);
  }
}

/// The email screen's state, by which way in it was opened.
final emailFormProvider = NotifierProvider.autoDispose
    .family<EmailController, EmailForm, SignInKind>(EmailController.new);
