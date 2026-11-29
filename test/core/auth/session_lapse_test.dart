// What the router follows to choose between "You've been signed out" and
// Welcome (decision 6): a lapse shows the first, a sign-out the person
// chose the second, and the two never pass through each other.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/session_lapse.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';

import '../../support/fake_auth.dart';

final riley = testPeople[3];

void main() {
  late FakeAuth auth;
  late ProviderContainer container;

  /// Every value the router would have been told of, in order.
  late List<SessionState> seen;

  void start(FakeAuth fake) {
    auth = fake;
    container = ProviderContainer(
      overrides: [authServiceProvider.overrideWithValue(auth)],
    );
    addTearDown(container.dispose);
    seen = [];
    container.listen(sessionStateProvider, (_, next) => seen.add(next));
  }

  SessionState now() => container.read(sessionStateProvider);

  setUp(() => start(FakeAuth.signedInAs(riley)));

  test('someone signed in is signedIn', () async {
    await pumpEventQueue();
    expect(now(), SessionState.signedIn);
    expect(container.read(sessionLapseProvider), isFalse);
  });

  test('a sign-out the person chose is signedOut', () async {
    auth.emit(null);
    await pumpEventQueue();

    expect(seen, [SessionState.signedOut]);
  });

  test('a lapse goes straight to lapsed', () async {
    auth.lapse();
    await pumpEventQueue();

    expect(seen, [SessionState.lapsed]);
    expect(container.read(sessionLapseProvider), isTrue);
  });

  test('signing in after a lapse goes straight to signedIn', () async {
    auth.lapse();
    await pumpEventQueue();
    seen.clear();

    auth.emit(riley);
    await pumpEventQueue();

    expect(seen, [SessionState.signedIn]);
    expect(container.read(sessionLapseProvider), isFalse);
  });

  test('Sign in again sets the lapse aside until the next one', () async {
    auth.lapse();
    await pumpEventQueue();

    container.read(sessionLapseProvider.notifier).acknowledge();
    await pumpEventQueue();
    expect(now(), SessionState.signedOut);

    auth.emit(riley);
    await pumpEventQueue();
    auth.lapse();
    await pumpEventQueue();
    expect(now(), SessionState.lapsed);
  });

  test('a lapse with nobody signed in already, as a cold start whose stored '
      'session couldn\'t be read, is lapsed', () async {
    start(FakeAuth.signedOut());
    expect(now(), SessionState.signedOut);

    auth.lapse();
    await pumpEventQueue();

    expect(seen, [SessionState.lapsed]);
  });

  test('a lapse heard before the app looked is lapsed from the start', () {
    start(FakeAuth.signedOut()..lapsed = true);

    expect(now(), SessionState.lapsed);
  });
}
