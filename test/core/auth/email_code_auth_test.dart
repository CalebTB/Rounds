// The real sign-in's requests to Supabase Auth, against a stand-in for it
// on this computer: what each one sends, and how each error becomes a
// problem the Sign in and Check your email screens can word, read by its
// code and status alone.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/email_code_auth.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/auth/signed_in_person.dart';
import 'package:rounds/core/auth/sign_in_failure.dart';
import 'package:rounds/core/theme/timing.dart';

import '../../support/fake_clock.dart';
import '../../support/fake_postgrest.dart';
import '../../support/fake_supabase_auth.dart';

const riley = '00000000-0000-4000-8000-000000000004';
const reviewer = 'review@rounds.test';

Matcher failsWith(SignInProblem problem, {Duration? wait}) => throwsA(
  isA<SignInFailure>()
      .having((f) => f.problem, 'problem', problem)
      .having((f) => f.wait, 'wait', wait),
);

void main() {
  late FakePostgrest server;
  late FakeClock clock;
  late EmailCodeAuth auth;

  setUp(() async {
    server = await FakePostgrest.start();
    server.answer = (request) => switch (authPath(request)) {
      'verify' || 'token' => (status: 200, body: sessionFor(riley)),
      _ => (status: 200, body: <String, Object?>{}),
    };
    clock = FakeClock(testToday);
    auth = EmailCodeAuth(
      authClientFor(server),
      clock: clock,
      reviewerEmail: reviewer,
    );
  });
  tearDown(() async {
    await auth.dispose();
    await server.stop();
  });

  group('sendCode', () {
    test('asks Supabase to email a link and a code to the tidied address, '
        'making the account if it is new', () async {
      await auth.sendCode('  Riley@Example.COM ');

      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(authPath(request), 'otp');
      final body = request.body! as Map<String, Object?>;
      expect(body['email'], 'riley@example.com');
      expect(body['create_user'], isTrue);
      // The PKCE challenge the link's code is exchanged with.
      expect(body['code_challenge'], isA<String>());
      // The link comes back to the app (decision 1).
      expect(request.query['redirect_to'], AppConfig.emailRedirect);
    });

    test('passes the CAPTCHA token through to Supabase Auth', () async {
      await auth.sendCode('riley@example.com', captchaToken: 'turnstile-1');

      final body = server.seen.single.body! as Map<String, Object?>;
      expect(body['gotrue_meta_security'], {'captcha_token': 'turnstile-1'});
    });

    test('sends no CAPTCHA token when it has none', () async {
      await auth.sendCode('riley@example.com');

      final body = server.seen.single.body! as Map<String, Object?>;
      expect(body['gotrue_meta_security'], {'captcha_token': null});
    });

    for (final typed in ['', 'riley', 'riley@', '@example.com', 'ri ley@x.io']) {
      test('"$typed" is invalidEmail, and nothing is sent', () async {
        await expectLater(
          auth.sendCode(typed),
          failsWith(SignInProblem.invalidEmail),
        );
        expect(server.seen, isEmpty);
      });
    }

    for (final code in ['validation_failed', 'email_address_invalid']) {
      test('$code is invalidEmail', () async {
        server.answer = (_) => authError(code, status: 400);
        await expectLater(
          auth.sendCode('riley@example.com'),
          failsWith(SignInProblem.invalidEmail),
        );
      });
    }

    test('a second code within the minute is resendTooSoon, with the rest '
        'of the minute, and nothing is sent', () async {
      await auth.sendCode('riley@example.com');
      clock.current = clock.current.add(const Duration(seconds: 20));

      await expectLater(
        auth.sendCode('RILEY@example.com'),
        failsWith(
          SignInProblem.resendTooSoon,
          wait: const Duration(seconds: 40),
        ),
      );
      expect(server.seen, hasLength(1));
    });

    test('a second code once the minute is up is sent', () async {
      await auth.sendCode('riley@example.com');
      clock.current = clock.current.add(SignInTiming.resendAfter);

      await auth.sendCode('riley@example.com');
      expect(server.seen, hasLength(2));
    });

    test('a failed send starts no minute', () async {
      server.answer = (_) => authError('unexpected_failure', status: 500);
      await expectLater(
        auth.sendCode('riley@example.com'),
        failsWith(SignInProblem.other),
      );
      server.answer = (_) => (status: 200, body: <String, Object?>{});
      await auth.sendCode('riley@example.com');
      expect(server.seen, hasLength(2));
    });

    for (final (code, status) in [
      ('over_email_send_rate_limit', 429),
      ('over_request_rate_limit', 429),
      (null, 429),
    ]) {
      test('${code ?? 'no code'} with a $status is tooManyTries, for the '
          'two minutes decision 8 sets', () async {
        server.answer = (_) => (
          status: status,
          body: {'code': ?code, 'message': 'For security purposes, you can '
              'only request this after 37 seconds.'},
        );
        await expectLater(
          auth.sendCode('riley@example.com'),
          failsWith(
            SignInProblem.tooManyTries,
            wait: SignInTiming.tooManyTriesWait,
          ),
        );
      });
    }

    for (final (code, status) in [
      ('signup_disabled', 422),
      ('email_address_not_authorized', 400),
      ('unexpected_failure', 500),
    ]) {
      test('$code with a $status is other', () async {
        server.answer = (_) => authError(code, status: status);
        await expectLater(
          auth.sendCode('riley@example.com'),
          failsWith(SignInProblem.other),
        );
      });
    }

    test('no connection is offline', () async {
      await server.goOffline();
      await expectLater(
        auth.sendCode('riley@example.com'),
        failsWith(SignInProblem.offline),
      );
    });
  });

  group('verifyCode', () {
    test('checks the code as an email code, and signs in', () async {
      final heard = <SignedInPerson?>[];
      auth.changes.listen(heard.add);

      await auth.verifyCode(' Riley@example.com', ' 123456 ');

      final request = server.seen.single;
      expect(authPath(request), 'verify');
      expect(request.body, containsPair('type', 'email'));
      expect(request.body, containsPair('email', 'riley@example.com'));
      expect(request.body, containsPair('token', '123456'));
      await pumpEventQueue();
      expect(heard, [const SignedInPerson(id: riley)]);
      expect(auth.current, const SignedInPerson(id: riley));
      expect(auth.lapsed, isFalse);
    });

    group('otp_expired, which Supabase gives a wrong code and an expired '
        'one alike,', () {
      setUp(() async {
        await auth.sendCode('riley@example.com');
        server.answer = (_) => authError('otp_expired', status: 403);
      });

      test('is wrongCode within the code\'s 10 minutes', () async {
        clock.current = clock.current.add(
          SignInTiming.codeLasts - const Duration(seconds: 1),
        );
        await expectLater(
          auth.verifyCode('riley@example.com', '000000'),
          failsWith(SignInProblem.wrongCode),
        );
      });

      test('is expiredCode once they are up', () async {
        clock.current = clock.current.add(SignInTiming.codeLasts);
        await expectLater(
          auth.verifyCode('riley@example.com', '123456'),
          failsWith(SignInProblem.expiredCode),
        );
      });

      test('is expiredCode for an address this phone sent no code to', () async {
        await expectLater(
          auth.verifyCode('jordan@example.com', '123456'),
          failsWith(SignInProblem.expiredCode),
        );
      });
    });

    test('over_request_rate_limit is tooManyTries, for two minutes', () async {
      server.answer = (_) => authError('over_request_rate_limit', status: 429);
      await expectLater(
        auth.verifyCode('riley@example.com', '123456'),
        failsWith(
          SignInProblem.tooManyTries,
          wait: SignInTiming.tooManyTriesWait,
        ),
      );
    });

    test('anything else is other', () async {
      server.answer = (_) => authError('unexpected_failure', status: 500);
      await expectLater(
        auth.verifyCode('riley@example.com', '123456'),
        failsWith(SignInProblem.other),
      );
    });

    test('no connection is offline', () async {
      await server.goOffline();
      await expectLater(
        auth.verifyCode('riley@example.com', '123456'),
        failsWith(SignInProblem.offline),
      );
    });
  });

  group('signInWithLink', () {
    test('checks the link\'s token hash as an email sign-in, with no '
        'address, and signs in', () async {
      final heard = <SignedInPerson?>[];
      auth.changes.listen(heard.add);

      await auth.signInWithLink('pkce_1a2b3c');

      final request = server.seen.single;
      expect(authPath(request), 'verify');
      expect(request.body, containsPair('type', 'email'));
      expect(request.body, containsPair('token_hash', 'pkce_1a2b3c'));
      expect(request.body, isNot(contains('email')));
      expect(request.body, isNot(contains('token')));
      await pumpEventQueue();
      expect(heard, [const SignedInPerson(id: riley)]);
      expect(auth.current, const SignedInPerson(id: riley));
    });

    test('otp_expired, a link past its 10 minutes or already used, is '
        'expiredCode', () async {
      server.answer = (_) => authError('otp_expired', status: 403);
      await expectLater(
        auth.signInWithLink('pkce_1a2b3c'),
        failsWith(SignInProblem.expiredCode),
      );
    });

    test('over_request_rate_limit is tooManyTries, for two minutes', () async {
      server.answer = (_) => authError('over_request_rate_limit', status: 429);
      await expectLater(
        auth.signInWithLink('pkce_1a2b3c'),
        failsWith(
          SignInProblem.tooManyTries,
          wait: SignInTiming.tooManyTriesWait,
        ),
      );
    });

    test('any other error is other', () async {
      server.answer = (_) => authError('unexpected_failure', status: 500);
      await expectLater(
        auth.signInWithLink('pkce_1a2b3c'),
        failsWith(SignInProblem.other),
      );
    });
  });

  group('the reviewer', () {
    test('uses a password, whatever the case and spaces', () {
      expect(auth.usesPassword(reviewer), isTrue);
      expect(auth.usesPassword(' Review@Rounds.TEST '), isTrue);
      expect(auth.usesPassword('riley@example.com'), isFalse);
    });

    test('nobody uses a password when the app config names no reviewer', () {
      final noReviewer = EmailCodeAuth(authClientFor(server), clock: clock);
      addTearDown(noReviewer.dispose);
      expect(noReviewer.usesPassword(''), isFalse);
      expect(noReviewer.usesPassword(reviewer), isFalse);
    });

    test('signs in with the password', () async {
      await auth.signInWithPassword(reviewer, 'from the review notes');

      final request = server.seen.single;
      expect(authPath(request), 'token');
      expect(request.query['grant_type'], 'password');
      expect(request.body, containsPair('email', reviewer));
      expect(request.body, containsPair('password', 'from the review notes'));
      expect(auth.current, const SignedInPerson(id: riley));
    });

    test('passes the CAPTCHA token through with the password', () async {
      await auth.signInWithPassword(
        reviewer,
        'from the review notes',
        captchaToken: 'turnstile-2',
      );

      expect(
        server.seen.single.body,
        containsPair('gotrue_meta_security', {'captcha_token': 'turnstile-2'}),
      );
    });

    test('a wrong password is wrongPassword', () async {
      server.answer = (_) => authError('invalid_credentials', status: 400);
      await expectLater(
        auth.signInWithPassword(reviewer, 'guess'),
        failsWith(SignInProblem.wrongPassword),
      );
    });

    test('no connection is offline', () async {
      await server.goOffline();
      await expectLater(
        auth.signInWithPassword(reviewer, 'from the review notes'),
        failsWith(SignInProblem.offline),
      );
    });

    test('nobody else can sign in with a password', () async {
      await expectLater(
        auth.signInWithPassword('riley@example.com', 'anything'),
        throwsArgumentError,
      );
      expect(server.seen, isEmpty);
    });
  });
}
