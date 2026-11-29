// How the real sign-in tells a sign-out the person chose from a session
// that lapsed (decision 6), from what Supabase Auth's own client emits
// when it is driven against a stand-in for Supabase Auth on this computer.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/email_code_auth.dart';
import 'package:rounds/core/auth/signed_in_person.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_clock.dart';
import '../../support/fake_postgrest.dart';
import '../../support/fake_supabase_auth.dart';

const riley = '00000000-0000-4000-8000-000000000004';
const rileyIn = SignedInPerson(id: riley);

void main() {
  late FakePostgrest server;
  late GoTrueClient client;
  late EmailCodeAuth auth;

  /// Everything the sign-in emits, on both its streams, in order.
  late List<Object?> heard;

  EmailCodeAuth listenTo(GoTrueClient client) {
    final made = EmailCodeAuth(client, clock: FakeClock(testToday));
    made.changes.listen((person) => heard.add(person), onError: heard.add);
    made.lapsedChanges.listen((lapsed) => heard.add('lapsed: $lapsed'));
    addTearDown(made.dispose);
    return made;
  }

  setUp(() async {
    server = await FakePostgrest.start();
    server.answer = (request) => switch (authPath(request)) {
      'verify' => (status: 200, body: sessionFor(riley)),
      'logout' => (status: 204, body: null),
      _ => authError('refresh_token_not_found', status: 400),
    };
    client = authClientFor(server);
    heard = [];
    auth = listenTo(client);
  });
  tearDown(() => server.stop());

  Future<void> signIn() async {
    await auth.verifyCode('riley@example.com', '123456');
    await pumpEventQueue();
    heard.clear();
  }

  test('signing out is chosen, not a lapse', () async {
    await signIn();

    await auth.signOut();
    await pumpEventQueue();

    expect(heard, [null]);
    expect(auth.lapsed, isFalse);
  });

  test('a refresh Supabase refuses (a revoked session, a deleted account) '
      'is a lapse, heard before nobody is signed in', () async {
    await signIn();

    await expectLater(client.refreshSession(), throwsA(isA<AuthException>()));
    await pumpEventQueue();

    expect(heard, ['lapsed: true', null]);
    expect(auth.lapsed, isTrue);
    expect(auth.current, isNull);
  });

  test('signing in after a lapse ends it, after the person is heard', () async {
    await signIn();
    await expectLater(client.refreshSession(), throwsA(isA<AuthException>()));
    await pumpEventQueue();
    heard.clear();

    await auth.verifyCode('riley@example.com', '123456');
    await pumpEventQueue();

    expect(heard, [rileyIn, 'lapsed: false']);
    expect(auth.lapsed, isFalse);
  });

  test('a refresh with no answer is not a lapse: the session stays, and '
      'the error is passed on', () async {
    await signIn();

    // What Supabase Auth's client does when a refresh can't reach the
    // server (`_doRefresh`, a retryable failure): an error on the stream,
    // and the session kept. Its own retries take ten seconds to give up.
    // ignore: invalid_use_of_internal_member
    client.notifyException(AuthRetryableFetchException());
    await pumpEventQueue();

    expect(heard, [isA<AuthRetryableFetchException>()]);
    expect(auth.lapsed, isFalse);
    expect(auth.current, rileyIn);
  });

  group('a cold start', () {
    test('whose stored session Supabase refuses to refresh is a lapse', () async {
      // As `supabase_flutter` starts: the stored session first, then its
      // refresh, because it has run out (`recoverSession`, which refreshes
      // as `refreshSession` does).
      await client.setInitialSession(storedSession(riley, expired: true));
      await pumpEventQueue();
      expect(auth.current, rileyIn);

      await expectLater(client.refreshSession(), throwsA(isA<AuthException>()));
      await pumpEventQueue();

      expect(heard, [rileyIn, 'lapsed: true', null]);
      expect(auth.lapsed, isTrue);
    });

    test('whose stored session can\'t be read is a lapse, with nobody signed '
        'in throughout', () async {
      await expectLater(
        client.setInitialSession('{}'),
        throwsA(isA<AuthException>()),
      );
      await pumpEventQueue();

      expect(heard, ['lapsed: true', isA<AuthException>()]);
      expect(auth.lapsed, isTrue);
      expect(auth.current, isNull);
    });

    test('whose lapse came before the sign-in was made still hears it', () async {
      final early = authClientFor(server);
      await early.setInitialSession(storedSession(riley, expired: true));
      await expectLater(early.refreshSession(), throwsA(isA<AuthException>()));

      final madeAfter = listenTo(early);
      await pumpEventQueue();

      expect(madeAfter.lapsed, isTrue);
      expect(madeAfter.current, isNull);
    });

    test('with no stored session is no lapse', () async {
      final fresh = listenTo(authClientFor(server));
      await pumpEventQueue();

      expect(fresh.lapsed, isFalse);
      expect(fresh.current, isNull);
    });
  });
}
