// Closing and reopening the app keeps you signed in (Sprint 4's third
// "Done when"), as far as it can run without a phone: Supabase started
// exactly as `main.dart` starts it, `Supabase.initialize` with the address
// and the publishable key, against the LOCAL stack, and the app's own
// providers read from it with nothing replaced.
//
// The session is kept between runs in the phone's Keychain or Keystore
// (`SecureSessionStorage`, Sprint 14.5), here an in-memory stand-in. The
// phone's preferences are a stand-in that answers the plugin's own channel,
// so what is kept there is exactly what the plugin writes, and no session
// ever is. What can't run here: the app really being killed and started by
// the phone, and the phone's keychain or storage itself. Those are the
// phone steps.
//
// Each test signs up an address of its own by its emailed code (two
// emails a run), and leaves nothing kept on the stand-in phone.
//
// Run it with the local stack up (supabase start):
//   flutter test --tags local_stack --run-skipped test/local_stack/cold_start_local_stack_test.dart
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
@Tags(['local_stack'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/email_code_auth.dart';
import 'package:rounds/core/auth/secure_session_storage.dart';
import 'package:rounds/core/auth/session_lapse.dart';
import 'package:rounds/core/auth/signed_in_person.dart';
import 'package:rounds/core/ids/random_uuid.dart';
import 'package:rounds/core/navigation/route_gate.dart';
import 'package:rounds/core/setup/setup_stage.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:rounds/features/profile/supabase_profile_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/fake_clock.dart';
import '../support/memory_secure_values.dart';
import 'local_stack.dart';
import 'mailpit.dart';

/// The phone's preferences, as the shared_preferences plugin's own channel
/// answers, and its Keychain, where the session is kept between runs.
class PhonePreferences {
  /// The phone's Keychain or Keystore.
  final keychain = MemorySecureValues();

  static const _channel = MethodChannel(
    'plugins.flutter.io/shared_preferences',
  );

  /// Everything kept, by the plugin's own keys (`flutter.` and the name).
  final kept = <String, Object>{};

  void install() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          final args = (call.arguments as Map?)?.cast<String, Object?>();
          switch (call.method) {
            case 'getAll':
            case 'getAllWithParameters':
              return Map<String, Object>.of(kept);
            case 'setString':
            case 'setBool':
            case 'setInt':
            case 'setDouble':
            case 'setStringList':
              kept[args!['key']! as String] = args['value']!;
              return true;
            case 'remove':
              kept.remove(args!['key']);
              return true;
            case 'clear':
            case 'clearWithParameters':
              kept.clear();
              return true;
          }
          return null;
        });
  }

  /// The session kept for the stack at [url], or null. Never in the
  /// preferences, under the key `supabase_flutter` used to keep it at.
  String? sessionFor(String url) {
    final key = SecureSessionStorage.sessionKeyFor(url);
    expect(kept['flutter.$key'], isNull, reason: 'no session in preferences');
    return keychain.kept[key];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The test binding answers every HTTP request with a 400. This file
  // talks to the real local stack.
  HttpOverrides.global = null;

  late LocalStack stack;
  late Mailpit mailpit;
  final phone = PhonePreferences()..install();

  setUpAll(() async {
    stack = await LocalStack.find();
    mailpit = Mailpit(stack.mailpitUrl);
  });
  tearDownAll(() async {
    mailpit.close();
    await stack.close();
  });

  /// The app starting, as `main.dart` starts it.
  ///
  /// `Supabase.initialize` returns before its recovery of the kept session
  /// (`recoverSession`) is done. This waits for it, as the phone has long
  /// before anything refreshes: a refresh that fails while the recovery is
  /// still saving the session is set aside by Supabase Auth's client,
  /// which then keeps the session until the next one.
  Future<void> startTheApp() async {
    await Supabase.initialize(
      url: stack.url,
      publishableKey: stack.publishableKey,
      authOptions: FlutterAuthClientOptions(
        localStorage: SecureSessionStorage(
          supabaseUrl: stack.url,
          values: phone.keychain,
        ),
      ),
    );
    await pumpEventQueue();
  }

  /// The app's providers, as `ProviderScope` in `main.dart` makes them,
  /// with nothing replaced, followed as the router follows them: it
  /// listens to the route gate from the start (`routerProvider`). Riverpod
  /// pauses a provider nobody listens to, so a read alone would see a
  /// sign-out late.
  ProviderContainer appProviders() {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container.listen(
      routeGateProvider,
      (_, _) {},
      fireImmediately: true,
    );
    addTearDown(router.close);
    return container;
  }

  /// The app closing: everything in memory gone, the kept preferences left.
  Future<void> closeTheApp() async {
    if (Supabase.instance.isInitialized) await Supabase.instance.dispose();
  }

  /// Leaves the stand-in phone as it found it: signed out, nothing kept.
  tearDown(() async {
    if (Supabase.instance.isInitialized) {
      await Supabase.instance.client.auth.signOut(scope: SignOutScope.local);
      await pumpEventQueue();
    }
    await closeTheApp();
    expect(phone.sessionFor(stack.url), isNull);
  });

  /// A new address, signed in by its emailed code on the running app.
  /// Returns its account's id.
  Future<String> signInByCode() async {
    final address = 'new-${randomUuid()}@example.test';
    final auth = EmailCodeAuth(
      Supabase.instance.client.auth,
      clock: FakeClock(testToday),
    );
    addTearDown(auth.dispose);
    await auth.sendCode(address);
    await auth.verifyCode(address, await mailpit.codeFor(address));
    await pumpEventQueue();
    return auth.current!.id;
  }

  /// The route gate once the setup gate has looked the person up.
  Future<RouteGate> settledGate(ProviderContainer app) async {
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (app.read(routeGateProvider).stage == SetupStage.checking) {
      if (DateTime.now().isAfter(deadline)) break;
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    return app.read(routeGateProvider);
  }

  test('with nothing kept, the app starts signed out, on Welcome', () async {
    await startTheApp();
    final app = appProviders();
    expect(app.read(currentPersonProvider), isNull);
    expect(
      await settledGate(app),
      const RouteGate(
        session: SessionState.signedOut,
        stage: SetupStage.signedOut,
      ),
    );
  });

  test('a session signed in by code is kept, and the next start restores '
      'it: signed in as the same account, past Welcome, and the server '
      'takes it', () async {
    await startTheApp();
    final id = await signInByCode();
    await SupabaseProfileRepository(Supabase.instance.client).saveProfile(
      id,
      ProfileDraft(firstName: 'Quinn', birthMonth: 5, birthDay: 6),
    );
    final kept = phone.sessionFor(stack.url);
    expect(kept, isNotNull, reason: 'the session is kept on the phone');
    expect(kept, contains(id));

    await closeTheApp();
    expect(phone.sessionFor(stack.url), kept, reason: 'closing keeps it');

    await startTheApp();
    final app = appProviders();
    expect(app.read(currentPersonProvider), SignedInPerson(id: id));
    expect(app.read(sessionStateProvider), SessionState.signedIn);
    expect(
      await settledGate(app),
      const RouteGate(
        session: SessionState.signedIn,
        stage: SetupStage.needsGroup,
      ),
      reason: 'with a profile and no group, it opens on Join, not Welcome',
    );

    // The restored session works on the server: Supabase Auth knows it,
    // and its refresh token gets a new one, as it will once the hour's
    // access token runs out.
    final client = Supabase.instance.client;
    expect((await client.auth.getUser()).user?.id, id);
    final refreshed = await client.auth.refreshSession();
    expect(refreshed.session?.user.id, id);
    await pumpEventQueue();
    expect(app.read(sessionStateProvider), SessionState.signedIn);
    expect(app.read(sessionLapseProvider), isFalse);
  });

  test('a kept session revoked on the server (as from the dashboard) still '
      'opens signed in, and lapses to the signed-out screen at its next '
      'refresh', () async {
    await startTheApp();
    final id = await signInByCode();
    final kept = phone.sessionFor(stack.url)!;
    await closeTheApp();

    // Every session of the account revoked, from somewhere else.
    final elsewhere = stack.emailClient();
    await elsewhere.auth.recoverSession(kept);
    expect(elsewhere.auth.currentUser?.id, id);
    await elsewhere.auth.signOut(scope: SignOutScope.global);

    await startTheApp();
    final app = appProviders();
    expect(
      app.read(sessionStateProvider),
      SessionState.signedIn,
      reason:
          'its access token is still in its hour, so the start keeps it '
          'and asks the server nothing',
    );

    // What the app's own refresh does near the end of the hour.
    await expectLater(
      Supabase.instance.client.auth.refreshSession(),
      throwsA(isA<AuthException>()),
    );
    await pumpEventQueue();
    expect(app.read(currentPersonProvider), isNull);
    expect(app.read(sessionStateProvider), SessionState.lapsed);
    expect(phone.sessionFor(stack.url), isNull, reason: 'nothing kept');
  });
}
