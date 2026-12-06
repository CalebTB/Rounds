import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/auth/captcha_tokens_provider.dart';
import '../../core/auth/sign_in_failure.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/navigation/sign_in_landing.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'code_check.dart';
import 'code_sent.dart';

/// Check your email's state, and what it does through `EmailCodeSignIn`:
/// checks the code at its sixth digit, and sends a new one.
///
/// A code that matches signs the person in. The router would hand them to
/// the setup gate at once, so the check holds it first (`SignInLanding`),
/// and lets go once the boxes have turned mint (Motion 4), or at once when
/// the code didn't match.
class CodeController extends Notifier<CodeCheck> {
  CodeController(this.sent);

  final CodeSent sent;

  DateTime get _now => ref.read(clockProvider).now();

  @override
  CodeCheck build() => CodeCheck(sentAt: sent.at);

  /// The digits changed: after a wrong code, typing starts again.
  void typed(String code) {
    if (state.status == CodeEntryStatus.wrong) state = state.entering();
  }

  /// Checks [code], all six digits. Returns true when the server couldn't
  /// be reached, for the screen's problem toast, whose Retry checks the
  /// same code again; the digits stay.
  Future<bool> check(String code) async {
    if (state.status == CodeEntryStatus.checking ||
        state.status == CodeEntryStatus.accepted ||
        state.expired) {
      return false;
    }
    final signIn = ref.read(emailCodeSignInProvider);
    final landing = ref.read(signInLandingProvider.notifier);
    state = state.checking();
    landing.hold();
    try {
      await signIn
          .verifyCode(sent.email, code)
          .timeout(LoadingTiming.giveUpAfter);
    } on SignInFailure catch (failure) {
      landing.release();
      if (!ref.mounted) return false;
      switch (failure.problem) {
        case SignInProblem.wrongCode:
          state = state.wrong();
        case SignInProblem.expiredCode:
          state = state.expiredCode();
        case SignInProblem.tooManyTries:
          state = state.limitedUntil(_now.add(failure.wait!), fromCheck: true);
        case SignInProblem.invalidEmail ||
            SignInProblem.resendTooSoon ||
            SignInProblem.wrongPassword ||
            SignInProblem.offline ||
            SignInProblem.other:
          state = state.entering();
          return true;
      }
      return false;
    } on Exception {
      landing.release();
      if (ref.mounted) state = state.entering();
      return ref.mounted;
    }
    landing.landed();
    if (ref.mounted) state = state.accepted();
    return false;
  }

  /// The email's link opened the app but had run out or been used
  /// (decision 28): its code is spent too, so the screen says it has
  /// expired and offers a new one.
  void linkExpired() {
    if (state.status != CodeEntryStatus.accepted) state = state.expiredCode();
  }

  /// Sends a new code to the same address.
  Future<ResendOutcome> resend() async {
    if (state.sending || _now.isBefore(state.resendAt)) {
      return ResendOutcome.waiting;
    }
    final signIn = ref.read(emailCodeSignInProvider);
    state = state.sendingNew();
    // A fresh token for each resend: the last send spent its own.
    final token = await ref.read(captchaTokensProvider).next();
    if (!ref.mounted) return ResendOutcome.waiting;
    try {
      await signIn
          .sendCode(sent.email, captchaToken: token)
          .timeout(LoadingTiming.giveUpAfter);
    } on SignInFailure catch (failure) {
      if (!ref.mounted) return ResendOutcome.waiting;
      switch (failure.problem) {
        case SignInProblem.resendTooSoon || SignInProblem.tooManyTries:
          state = state.limitedUntil(_now.add(failure.wait!), fromCheck: false);
          return ResendOutcome.waiting;
        case SignInProblem.invalidEmail ||
            SignInProblem.wrongCode ||
            SignInProblem.expiredCode ||
            SignInProblem.wrongPassword ||
            SignInProblem.offline ||
            SignInProblem.other:
          state = state.notSending();
          return ResendOutcome.unreached;
      }
    } on Exception {
      if (ref.mounted) state = state.notSending();
      return ResendOutcome.unreached;
    }
    if (ref.mounted) state = state.freshCode(_now);
    return ResendOutcome.sent;
  }
}

/// Check your email's state, by the code it is for.
final codeCheckProvider = NotifierProvider.autoDispose
    .family<CodeController, CodeCheck, CodeSent>(CodeController.new);
