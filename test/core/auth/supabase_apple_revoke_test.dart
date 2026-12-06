// Revoking Apple's token through the `apple-revoke` function (Sprint 15):
// who counts as an Apple account, what is sent, and what each answer means.

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/apple_revoke.dart';
import 'package:rounds/core/auth/sign_in_failure.dart';
import 'package:rounds/core/auth/supabase_apple_revoke.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_apple_sign_in.dart';

/// A person signed in through [providers], as Supabase lists them.
User personWith(List<String> providers, {bool listed = true}) => User(
  id: 'u1',
  appMetadata: listed
      ? {'provider': providers.first, 'providers': providers}
      : {},
  userMetadata: const {},
  aud: 'authenticated',
  createdAt: '2026-12-01T00:00:00Z',
  identities: [
    for (final provider in providers)
      UserIdentity(
        id: 'i-$provider',
        userId: 'u1',
        identityData: const {},
        identityId: 'i-$provider',
        provider: provider,
        createdAt: null,
        lastSignInAt: null,
      ),
  ],
);

/// The functions client, stood in for: it records each call and answers
/// [status], throwing as the real one does for anything but a success, or
/// throws [error].
class FakeFunctions implements FunctionsClient {
  final invoked = <(String, Object?)>[];
  int status = 204;
  Object? error;

  @override
  Future<FunctionResponse> invoke(
    String functionName, {
    Map<String, String>? headers,
    Object? body,
    Iterable<dynamic>? files,
    Map<String, dynamic>? queryParameters,
    HttpMethod method = HttpMethod.post,
    String? region,
    Future<void>? abortSignal,
  }) async {
    invoked.add((functionName, body));
    final failure = error;
    if (failure != null) throw failure;
    if (status >= 300) throw FunctionsHttpException(status: status);
    return FunctionResponse(status: status);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeAppleIdentity apple;
  late FakeFunctions functions;
  User? user;

  SupabaseAppleRevoke revoke() => SupabaseAppleRevoke(
    currentUser: () => user,
    functions: functions,
    apple: apple,
  );

  setUp(() {
    apple = FakeAppleIdentity();
    functions = FakeFunctions();
    user = personWith(['apple']);
  });

  test("an email account isn't Apple's: no sheet, no call", () async {
    user = personWith(['email']);
    expect(await revoke().revokeIfApple(), AppleRevokeOutcome.notApple);
    expect(apple.codeAsks, 0);
    expect(functions.invoked, isEmpty);
  });

  test('nobody signed in is not Apple', () async {
    user = null;
    expect(await revoke().revokeIfApple(), AppleRevokeOutcome.notApple);
    expect(apple.codeAsks, 0);
  });

  test("Apple among the providers, or the identities, is Apple's", () {
    expect(
      SupabaseAppleRevoke.signedInWithApple(personWith(['email', 'apple'])),
      isTrue,
    );
    expect(
      SupabaseAppleRevoke.signedInWithApple(
        personWith(['apple'], listed: false),
      ),
      isTrue,
    );
  });

  test("an Apple account sends Apple's code to apple-revoke", () async {
    expect(await revoke().revokeIfApple(), AppleRevokeOutcome.revoked);
    expect(apple.codeAsks, 1);
    expect(functions.invoked, hasLength(1));
    final (name, body) = functions.invoked.single;
    expect(name, 'apple-revoke');
    expect(body, {'authorization_code': 'apple-authorization-code'});
  });

  test("a closed Apple sheet is cancelled, and nothing is sent", () async {
    apple.code = null;
    expect(await revoke().revokeIfApple(), AppleRevokeOutcome.cancelled);
    expect(functions.invoked, isEmpty);
  });

  test("Apple's sheet failing is a failure", () async {
    apple.error = const SignInFailure(SignInProblem.other);
    expect(await revoke().revokeIfApple(), AppleRevokeOutcome.failed);
    expect(functions.invoked, isEmpty);
  });

  for (final status in [400, 401, 409, 502, 503]) {
    test('the function answering $status is a failure', () async {
      functions.status = status;
      expect(await revoke().revokeIfApple(), AppleRevokeOutcome.failed);
    });
  }

  test('no answer is a failure', () async {
    functions.error = const FunctionsFetchException(details: 'offline');
    expect(await revoke().revokeIfApple(), AppleRevokeOutcome.failed);
  });

  test('only 204 is revoked', () {
    expect(SupabaseAppleRevoke.outcomeOf(204), AppleRevokeOutcome.revoked);
    expect(SupabaseAppleRevoke.outcomeOf(200), AppleRevokeOutcome.failed);
    expect(SupabaseAppleRevoke.outcomeOf(0), AppleRevokeOutcome.failed);
  });
}
