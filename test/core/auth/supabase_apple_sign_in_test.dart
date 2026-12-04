// Sign in with Apple's request to Supabase Auth (Sprint 13), against a
// stand-in for it on this computer, with Apple's sheet stood in for: the
// nonce Apple is given is the SHA-256 of the one Supabase checks it with,
// a closed sheet asks nothing, and each failure becomes offline or other.
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/sign_in_failure.dart';
import 'package:rounds/core/auth/supabase_apple_sign_in.dart';

import '../../support/fake_apple_sign_in.dart';
import '../../support/fake_postgrest.dart';
import '../../support/fake_supabase_auth.dart';

const riley = '00000000-0000-4000-8000-000000000004';
const rawNonce = 'a-raw-nonce-for-this-test';

Matcher failsWith(SignInProblem problem) => throwsA(
  isA<SignInFailure>().having((f) => f.problem, 'problem', problem),
);

void main() {
  late FakePostgrest server;
  late FakeAppleIdentity apple;
  late SupabaseAppleSignIn signIn;

  setUp(() async {
    server = await FakePostgrest.start();
    server.answer = (request) => switch (authPath(request)) {
      'token' => (status: 200, body: sessionFor(riley)),
      _ => (status: 200, body: <String, Object?>{}),
    };
    apple = FakeAppleIdentity();
    signIn = SupabaseAppleSignIn(
      authClientFor(server),
      apple: apple,
      rawNonce: () => rawNonce,
    );
  });
  tearDown(() async {
    debugDefaultTargetPlatformOverride = null;
    await server.stop();
  });

  test("gives Apple the nonce's SHA-256, and Supabase Apple's token with "
      'the nonce itself; the account signs in', () async {
    expect(await signIn.signIn(), isTrue);

    expect(apple.hashedNonces, [
      sha256.convert(utf8.encode(rawNonce)).toString(),
    ]);
    final request = server.seen.single;
    expect(authPath(request), 'token');
    expect(request.query['grant_type'], 'id_token');
    final body = request.body! as Map<String, Object?>;
    expect(body['provider'], 'apple');
    expect(body['id_token'], 'apple-identity-token');
    expect(body['nonce'], rawNonce);
  });

  test('each sign-in makes a fresh nonce of its own', () async {
    final real = SupabaseAppleSignIn(authClientFor(server), apple: apple);
    await real.signIn();
    await real.signIn();
    expect(apple.hashedNonces.toSet(), hasLength(2));
  });

  test('closing Apple\'s sheet is false, and asks Supabase nothing', () async {
    apple.token = null;
    expect(await signIn.signIn(), isFalse);
    expect(server.seen, isEmpty);
  });

  test("Apple's own failure passes on as it is", () async {
    apple.error = const SignInFailure(SignInProblem.other);
    await expectLater(signIn.signIn(), failsWith(SignInProblem.other));
    expect(server.seen, isEmpty);
  });

  test('a token Supabase refuses is other', () async {
    server.answer = (_) => authError('bad_jwt', status: 400);
    await expectLater(signIn.signIn(), failsWith(SignInProblem.other));
  });

  test('no connection is offline', () async {
    await server.goOffline();
    await expectLater(signIn.signIn(), failsWith(SignInProblem.offline));
  });

  test('an iPhone offers it; an Android phone does not (decision 2)', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(signIn.available, isTrue);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(signIn.available, isFalse);
  });
}
