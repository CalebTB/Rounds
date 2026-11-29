import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/auth_service.dart';
import 'package:rounds/core/auth/signed_in_person.dart';
import 'package:rounds/core/auth/stand_in/stand_in_auth.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuth implements AuthService {
  _FakeAuth(this.current);

  @override
  SignedInPerson? current;
  final _changes = StreamController<SignedInPerson?>.broadcast();

  @override
  Stream<SignedInPerson?> get changes => _changes.stream;

  @override
  bool get lapsed => false;

  @override
  Stream<bool> get lapsedChanges => const Stream.empty();

  void emit(SignedInPerson? person) {
    current = person;
    _changes.add(person);
  }

  @override
  Future<void> signOut() async => emit(null);
}

void main() {
  const sam = SignedInPerson(id: '00000000-0000-4000-8000-000000000001');

  test('signedInPersonProvider starts with who is signed in now', () async {
    final container = ProviderContainer(
      overrides: [authServiceProvider.overrideWithValue(_FakeAuth(sam))],
    );
    addTearDown(container.dispose);
    container.listen(signedInPersonProvider, (_, _) {});

    expect(await container.read(signedInPersonProvider.future), sam);
  });

  test('signedInPersonProvider follows sign-out', () async {
    final auth = _FakeAuth(sam);
    final container = ProviderContainer(
      overrides: [authServiceProvider.overrideWithValue(auth)],
    );
    addTearDown(container.dispose);
    final seen = <SignedInPerson?>[];
    container.listen(
      signedInPersonProvider,
      (_, next) => next.whenData(seen.add),
      fireImmediately: true,
    );
    await container.read(signedInPersonProvider.future);

    await auth.signOut();
    await Future<void>.delayed(Duration.zero);

    expect(seen, [sam, null]);
  });

  test('the stand-in says how to fix a missing password', () async {
    final auth = StandInAuth(
      GoTrueClient(url: 'http://127.0.0.1:54321/auth/v1'),
      password: '',
    );

    expect(
      () => auth.signInAs(testPeople.first),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('TEST_PEOPLE_PASSWORD'),
        ),
      ),
    );
  });
}
