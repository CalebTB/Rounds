import 'dart:async';

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../clock/clock_provider.dart';
import '../config/app_config.dart';
import 'apple_revoke.dart';
import 'apple_sign_in.dart';
import 'auth_service.dart';
import 'email_code_auth.dart';
import 'email_code_sign_in.dart';
import 'sign_in_method.dart';
import 'signed_in_person.dart';
import 'supabase_apple_revoke.dart';
import 'supabase_apple_sign_in.dart';
import 'stand_in/sign_in_as.dart';
import 'stand_in/stand_in_auth.dart';

/// The real sign-in, in every build (decision 11). Read it through
/// [authServiceProvider] and [emailCodeSignInProvider].
final emailCodeAuthProvider = Provider<EmailCodeAuth>((ref) {
  final auth = EmailCodeAuth(
    Supabase.instance.client.auth,
    clock: ref.watch(clockProvider),
    reviewerEmail: AppConfig.reviewerEmail,
  );
  ref.onDispose(auth.dispose);
  return auth;
});

/// What every feature reads: who is signed in, and signing out.
final authServiceProvider = Provider<AuthService>(
  (ref) => ref.watch(emailCodeAuthProvider),
);

/// What the Sign in and Check your email screens call.
final emailCodeSignInProvider = Provider<EmailCodeSignIn>(
  (ref) => ref.watch(emailCodeAuthProvider),
);

/// Sign in with Apple (Sprint 13), on the same auth client as email, so
/// its session reaches the app through [authServiceProvider]'s changes.
final appleSignInProvider = Provider<AppleSignIn>(
  (ref) => SupabaseAppleSignIn(Supabase.instance.client.auth),
);

/// Revokes an Apple account's token before Delete account (Sprint 15),
/// through the `apple-revoke` function with the signed-in person's session.
final appleRevokeProvider = Provider<AppleRevoke>(
  (ref) => SupabaseAppleRevoke(
    currentUser: () => Supabase.instance.client.auth.currentUser,
    functions: Supabase.instance.client.functions,
  ),
);

/// The ways in the sign-in screens show a button for: those the app config
/// switches on (decision 2).
final signInMethodsProvider = Provider<List<SignInMethod>>(
  (ref) => SignInMethod.offered,
);

/// Whether Welcome offers "Sign in as" a test person: in development and
/// profile builds only (decision 11). Every reader also checks
/// `kReleaseMode` itself, a constant, so a release build keeps no route,
/// link or screen of it whatever this says; a test sets this false to see
/// the app as a release build shows it.
final signInAsOfferedProvider = Provider<bool>((ref) => !kReleaseMode);

/// The stand-in, for development and profile builds only (decision 11).
/// `kReleaseMode` is a constant, so a release build keeps none of what
/// follows the throw: no stand-in and no test people's password.
final standInAuthProvider = Provider<StandInAuth>((ref) {
  if (kReleaseMode) {
    throw StateError('"Sign in as" is for development and profile builds.');
  }
  return StandInAuth(
    Supabase.instance.client.auth,
    password: AppConfig.testPeoplePassword,
  );
});

/// Only the "Sign in as" screen reads this, and never in a release build.
final signInAsProvider = Provider<SignInAs>(
  (ref) => ref.watch(standInAuthProvider),
);

/// Who is signed in, starting with whoever is signed in now.
///
/// Listens to the changes at once, so a sign-out that lands before the
/// first value is read isn't lost.
final signedInPersonProvider = StreamProvider<SignedInPerson?>((ref) {
  final auth = ref.watch(authServiceProvider);
  final out = StreamController<SignedInPerson?>()..add(auth.current);
  final changes = auth.changes.listen(out.add, onError: out.addError);
  ref.onDispose(() {
    changes.cancel();
    out.close();
  });
  return out.stream;
});

/// Who is signed in, as a plain value: from the first emission of
/// [signedInPersonProvider] on, and from `AuthService.current` before it,
/// so it is right from the first frame. What the setup gate and the crew
/// read to know whose app this is.
final currentPersonProvider = Provider<SignedInPerson?>((ref) {
  final changes = ref.watch(signedInPersonProvider);
  if (changes.hasValue) return changes.value;
  return ref.watch(authServiceProvider).current;
});
