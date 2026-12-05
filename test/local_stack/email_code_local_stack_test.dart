// Sprint 4's sign-in through the app's real EmailCodeAuth, on the real
// SupabaseClient, against the LOCAL Supabase stack, where Supabase Auth's
// emails land in the stack's test inbox (Mailpit) and the code is read
// there, as a friend reads it in their email app. The unit tests talk to a
// stand-in for Supabase Auth; this proves the same calls against the real
// one, with the timings in supabase/config.toml (decision 7).
//
// Each test signs up an address of its own, new on every run
// (`new-<random>@example.test`), so nothing here depends on an earlier run.
// Supabase Auth sends at most 30 emails an hour on the local stack
// (`email_sent`), and this file sends four a run.
//
// Run it with the local stack up (supabase start):
//   flutter test --tags local_stack --run-skipped test/local_stack/email_code_local_stack_test.dart
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
@Tags(['local_stack'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/auth/email_code_auth.dart';
import 'package:rounds/core/auth/sign_in_failure.dart';
import 'package:rounds/core/auth/signed_in_person.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/ids/random_uuid.dart';
import 'package:rounds/core/theme/timing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/fake_clock.dart';
import 'local_stack.dart';
import 'mailpit.dart';

/// An address nobody has used: a new account on every run.
String freshAddress() => 'new-${randomUuid()}@example.test';

Matcher failsWith(SignInProblem problem, {Duration? wait}) => throwsA(
  isA<SignInFailure>()
      .having((f) => f.problem, 'problem', problem)
      .having((f) => f.wait, 'wait', wait),
);

/// A code that isn't [code]: its last digit moved on by one.
String notThe(String code) =>
    code.substring(0, 5) + ((int.parse(code[5]) + 1) % 10).toString();

void main() {
  late LocalStack stack;
  late Mailpit mailpit;

  setUpAll(() async {
    stack = await LocalStack.find();
    mailpit = Mailpit(stack.mailpitUrl);
  });
  tearDownAll(() async {
    mailpit.close();
    await stack.close();
  });

  /// The app's real sign-in on a client of its own, on [clock] (the
  /// phone's), as `emailCodeAuthProvider` makes it.
  (EmailCodeAuth, SupabaseClient) signInOn(
    FakeClock clock, {
    String reviewerEmail = '',
  }) {
    final client = stack.emailClient();
    final auth = EmailCodeAuth(
      client.auth,
      clock: clock,
      reviewerEmail: reviewerEmail,
    );
    addTearDown(auth.dispose);
    return (auth, client);
  }

  test('a code sent to a new address arrives, holds a 6-digit code and the '
      'link back to the app, and the code signs in a new account', () async {
    final address = freshAddress();
    final (auth, client) = signInOn(FakeClock(testToday));
    expect(auth.current, isNull);

    await auth.sendCode('  ${address.toUpperCase()} ');

    final emails = await mailpit.waitForEmails(address);
    expect(emails, hasLength(1), reason: 'one send, one email');
    final email = emails.single;
    expect(email.to, [address], reason: 'sent to the tidied address');
    expect(email.sixDigitRuns, hasLength(1), reason: email.html);
    // Sprint 13 brings the link beside the code (Sprint 4's decision 1 said
    // the code alone until then): one link, straight to the app's email
    // redirect with the token hash (decision 28), that the app signs in
    // with. The code below still signs in alone. The plain-text and HTML
    // parts each carry it, so every tappable thing in the email is that one
    // sign-in link.
    expect(email.links, isNotEmpty, reason: email.html);
    expect(
      email.links,
      everyElement(
        allOf(
          contains('${AppConfig.emailRedirect}?token_hash='),
          contains('type=email'),
        ),
      ),
    );
    final code = email.sixDigitRuns.single;
    expect(code, matches(RegExp(r'^[0-9]{6}$')));

    final heard = <SignedInPerson?>[];
    auth.changes.listen(heard.add);
    await auth.verifyCode(address, code);
    await pumpEventQueue();

    final session = client.auth.currentSession;
    expect(session, isNotNull);
    expect(session!.user.email, address);
    expect(session.user.emailConfirmedAt, isNotNull);
    expect(session.refreshToken, isNotEmpty);
    expect(auth.current, SignedInPerson(id: session.user.id));
    expect(heard, [SignedInPerson(id: session.user.id)]);
    expect(auth.lapsed, isFalse);
    expect(
      testPeople.map((p) => p.id),
      isNot(contains(session.user.id)),
      reason: 'a new account, not a test person',
    );
  });

  test('the email\'s link signs in on another phone, and spends the code; '
      'used again it is expiredCode', () async {
    final address = freshAddress();
    final (asker, askerClient) = signInOn(FakeClock(testToday));
    await asker.sendCode(address);
    final email = (await mailpit.waitForEmails(address)).single;
    final hash = RegExp(
      r'token_hash=([^&"\s]+)',
    ).firstMatch(email.html)?.group(1);
    expect(hash, isNotNull, reason: email.html);

    // Not the phone that asked: the link needs no PKCE verifier.
    final (other, otherClient) = signInOn(FakeClock(testToday));
    await other.signInWithLink(hash!);
    final session = otherClient.auth.currentSession;
    expect(session, isNotNull);
    expect(session!.user.email, address);
    expect(askerClient.auth.currentSession, isNull);

    await expectLater(
      asker.verifyCode(address, email.sixDigitRuns.single),
      failsWith(SignInProblem.wrongCode),
      reason: 'the link and the code are one sign-in',
    );
    final (third, _) = signInOn(FakeClock(testToday));
    await expectLater(
      third.signInWithLink(hash),
      failsWith(SignInProblem.expiredCode),
    );
  });

  test('a wrong code is wrongCode; past its 10 minutes by the phone\'s '
      'clock it is expiredCode; and the right code still signs in after '
      'both', () async {
    final address = freshAddress();
    final clock = FakeClock(testToday);
    final (auth, client) = signInOn(clock);
    await auth.sendCode(address);
    final code = await mailpit.codeFor(address);

    await expectLater(
      auth.verifyCode(address, notThe(code)),
      failsWith(SignInProblem.wrongCode),
    );
    expect(client.auth.currentSession, isNull);

    clock.current = clock.current.add(
      SignInTiming.codeLasts - const Duration(seconds: 1),
    );
    await expectLater(
      auth.verifyCode(address, notThe(code)),
      failsWith(SignInProblem.wrongCode),
      reason: 'a second short of its 10 minutes, it is still wrong',
    );

    clock.current = clock.current.add(const Duration(seconds: 1));
    await expectLater(
      auth.verifyCode(address, notThe(code)),
      failsWith(SignInProblem.expiredCode),
    );
    expect(client.auth.currentSession, isNull);

    // The local stack's own clock hasn't moved, so the code is still good
    // there: two wrong tries don't spend it.
    await auth.verifyCode(address, code);
    expect(client.auth.currentSession?.user.email, address);
  });

  test('a second code within the minute is resendTooSoon on the phone and '
      'sends nothing; from a phone with no record of the first, Supabase '
      'refuses it as tooManyTries', () async {
    final address = freshAddress();
    final clock = FakeClock(testToday);
    final (auth, _) = signInOn(clock);
    await auth.sendCode(address);
    await mailpit.waitForEmails(address);

    clock.current = clock.current.add(const Duration(seconds: 24));
    await expectLater(
      auth.sendCode(address),
      failsWith(
        SignInProblem.resendTooSoon,
        wait: SignInTiming.resendAfter - const Duration(seconds: 24),
      ),
    );

    // The same address from a phone that hasn't sent it one (another
    // phone, or this one after the app restarted): Supabase's own 60
    // seconds (`max_frequency`) refuse it.
    final (otherPhone, _) = signInOn(FakeClock(testToday));
    await expectLater(
      otherPhone.sendCode(address),
      failsWith(
        SignInProblem.tooManyTries,
        wait: SignInTiming.tooManyTriesWait,
      ),
    );

    // Give a stray send time to land before counting.
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(
      await mailpit.emailsTo(address),
      hasLength(1),
      reason: 'neither refused send emailed a code',
    );
  });

  test('an address that can\'t be one is invalidEmail before anything is '
      'sent', () async {
    final (auth, _) = signInOn(FakeClock(testToday));
    await expectLater(
      auth.sendCode('new-person@example'),
      failsWith(SignInProblem.invalidEmail),
    );
    expect(await mailpit.emailsTo('new-person@example'), isEmpty);
  });

  group(
    "the reviewer's password (decision 10), on a test person's account",
    () {
      // No reviewer account is made on the local stack. Sam's address stands
      // in for the reviewer's, with the seed's password: the same call, on
      // the same Supabase Auth.
      final sam = testPeople.first;

      test('the right password signs in, with no email sent', () async {
        final (auth, client) = signInOn(
          FakeClock(testToday),
          reviewerEmail: sam.email,
        );
        expect(auth.usesPassword(' ${sam.email.toUpperCase()}'), isTrue);

        await auth.signInWithPassword(sam.email, localTestPeoplePassword);

        expect(client.auth.currentUser?.id, sam.id);
        expect(auth.current, SignedInPerson(id: sam.id));
      });

      test('a wrong password is wrongPassword', () async {
        final (auth, client) = signInOn(
          FakeClock(testToday),
          reviewerEmail: sam.email,
        );
        await expectLater(
          auth.signInWithPassword(sam.email, '$localTestPeoplePassword-not'),
          failsWith(SignInProblem.wrongPassword),
        );
        expect(client.auth.currentSession, isNull);
      });
    },
  );
}
