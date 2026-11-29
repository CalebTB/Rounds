import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/theme.dart';

/// Whether a sign-in by code is landing: Check your email keeps the screen
/// for a moment after the code matches, so its boxes can turn mint one
/// after another and its tick pop in (Motion 4 · Code entry), before the
/// router hands the person to the setup gate.
///
/// Check your email holds it from just before the code is checked, since
/// the sign-in reaches the router while the check is still answering. It
/// lets go at once when the code didn't match, and [landed] lets go once
/// the mint wave has run and been seen: six boxes `durationStagger` apart,
/// each turning in `durationFast`, then `durationBase` to take it in, about
/// the board's own hold before the next screen.
class SignInLanding extends Notifier<bool> {
  Timer? _letGo;

  /// How long [landed] keeps the screen.
  static final Duration shownFor =
      AppDurations.durationStagger * (ComponentAmounts.codeDigits - 1) +
      AppDurations.durationFast +
      AppDurations.durationBase;

  @override
  bool build() {
    ref.onDispose(() => _letGo?.cancel());
    return false;
  }

  void hold() {
    _letGo?.cancel();
    state = true;
  }

  /// The code matched: let go once the wave has been seen.
  void landed() {
    _letGo?.cancel();
    _letGo = Timer(shownFor, release);
  }

  void release() {
    _letGo?.cancel();
    _letGo = null;
    state = false;
  }
}

final signInLandingProvider = NotifierProvider<SignInLanding, bool>(
  SignInLanding.new,
);
