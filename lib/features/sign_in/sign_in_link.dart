import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/auth/sign_in_failure.dart';
import '../../core/theme/theme.dart';

/// Signing in from the email's button (decision 28): the router hands each
/// sign-in link that opens the app to [follow]. A sign-in that lands moves
/// the router on by itself, through `AuthService.changes`.
///
/// The state is why the last link didn't sign in, or null. Check your
/// email and Welcome listen, say so, and call [seen].
class SignInLinkController extends Notifier<SignInProblem?> {
  /// The last link's token hash, for [retry].
  String? _last;

  bool _working = false;

  @override
  SignInProblem? build() => null;

  /// Signs in with [tokenHash], unless someone is signed in already: an old
  /// email's link then does nothing. A link that comes while one is being
  /// checked waits for nothing and does nothing.
  Future<void> follow(String tokenHash) async {
    if (_working || ref.read(authServiceProvider).current != null) return;
    _last = tokenHash;
    _working = true;
    state = null;
    try {
      await ref
          .read(emailCodeSignInProvider)
          .signInWithLink(tokenHash)
          .timeout(LoadingTiming.giveUpAfter);
    } on SignInFailure catch (failure) {
      if (ref.mounted) state = failure.problem;
    } on Exception {
      // Out of reach, or given up on: TimeoutException is one too.
      if (ref.mounted) state = SignInProblem.offline;
    } finally {
      _working = false;
    }
  }

  /// Tries the last link again, after a failure that wasn't the link's.
  Future<void> retry() async {
    final last = _last;
    if (last != null) await follow(last);
  }

  /// The failure has been shown.
  void seen() => state = null;
}

/// Why the last sign-in link didn't sign in, or null.
final signInLinkProvider =
    NotifierProvider<SignInLinkController, SignInProblem?>(
      SignInLinkController.new,
    );
