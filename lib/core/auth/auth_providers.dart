import 'dart:async';

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import 'auth_service.dart';
import 'signed_in_person.dart';
import 'stand_in/sign_in_as.dart';
import 'stand_in/stand_in_auth.dart';

/// The stand-in, for development builds only. A release build has no way
/// in until Sprint 4 puts the real sign-in behind [authServiceProvider].
final standInAuthProvider = Provider<StandInAuth>((ref) {
  if (kReleaseMode) {
    throw StateError('Release builds get real sign-in in Sprint 4.');
  }
  return StandInAuth(
    Supabase.instance.client.auth,
    password: AppConfig.testPeoplePassword,
  );
});

/// What every feature reads. Sprint 4 points this at the real sign-in.
final authServiceProvider = Provider<AuthService>(
  (ref) => ref.watch(standInAuthProvider),
);

/// Only the "Sign in as" screen reads this.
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
