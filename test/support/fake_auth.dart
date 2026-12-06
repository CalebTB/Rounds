import 'dart:async';

import 'package:rounds/core/auth/auth_service.dart';
import 'package:rounds/core/auth/signed_in_person.dart';
import 'package:rounds/core/auth/stand_in/sign_in_as.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';

/// An [AuthService] the test drives. It says who is signed in, emits only
/// when the test calls [emit] or [lapse], and counts sign-outs without
/// acting on them, so a test can check the call and the app's answer
/// separately.
class FakeAuth implements AuthService {
  FakeAuth.signedOut() : current = null;

  FakeAuth.signedInAs(TestPerson person)
    : current = SignedInPerson(id: person.id, email: person.email);

  @override
  SignedInPerson? current;

  final _changes = StreamController<SignedInPerson?>.broadcast();

  /// How many times something asked to sign out.
  int signOuts = 0;

  /// When set, each sign-out fails with it.
  Object? signOutError;

  @override
  Stream<SignedInPerson?> get changes => _changes.stream;

  @override
  bool lapsed = false;

  final _lapses = StreamController<bool>.broadcast(sync: true);

  @override
  Stream<bool> get lapsedChanges => _lapses.stream;

  /// What Supabase would emit once a sign-in or a sign-out the person chose
  /// lands. A sign-in ends a lapse, after the person is emitted, as the
  /// real one does.
  void emit(TestPerson? person) {
    current = person == null
        ? null
        : SignedInPerson(id: person.id, email: person.email);
    _changes.add(current);
    if (current != null) _setLapsed(false);
  }

  /// What Supabase would emit when a session ends that nobody chose to end:
  /// the lapse first, then nobody signed in.
  void lapse() {
    _setLapsed(true);
    current = null;
    _changes.add(null);
  }

  void _setLapsed(bool value) {
    if (lapsed == value) return;
    lapsed = value;
    _lapses.add(value);
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    final failure = signOutError;
    if (failure != null) throw failure;
  }
}

/// A [SignInAs] that records who was picked. While [hold] is set each
/// sign-in waits on it; with [error] set each sign-in fails with it.
class FakeSignInAs implements SignInAs {
  final picked = <TestPerson>[];

  /// The CAPTCHA token each sign-in came with, in step with [picked].
  final tokens = <String?>[];
  Completer<void>? hold;
  Object? error;

  @override
  Future<void> signInAs(TestPerson person, {String? captchaToken}) async {
    picked.add(person);
    tokens.add(captchaToken);
    final waiting = hold;
    if (waiting != null) await waiting.future;
    final failure = error;
    if (failure != null) throw failure;
  }
}
