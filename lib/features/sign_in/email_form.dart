import 'package:flutter/foundation.dart';

import 'code_sent.dart';

/// What is wrong with what was typed, under its field.
enum EmailProblem {
  /// The address can't be one (MvpEmailError).
  invalidEmail,

  /// The reviewer's password isn't right (decision 10).
  wrongPassword,
}

/// Where the email screen is: sending a code, or, for Apple's reviewer's
/// address alone, signing in with a password (decision 10).
enum EmailStep { code, password }

/// The Sign in and Log in screen's state, fresh each time it opens.
@immutable
class EmailForm {
  const EmailForm({
    this.email = '',
    this.password = '',
    this.step = EmailStep.code,
    this.problem,
    this.tries = 0,
    this.waitUntil,
    this.working = false,
  });

  final String email;
  final String password;
  final EmailStep step;
  final EmailProblem? problem;

  /// How many tries a field has refused, so it shakes again on each
  /// (Motion 15).
  final int tries;

  /// Until when Supabase is limiting sign-in, by the `Clock`: the board's
  /// "Try again in 1:54" (MvpEmailLimit). Null when it isn't.
  final DateTime? waitUntil;

  /// Whether a code is being sent, or the password checked.
  final bool working;

  /// Whether the main button has something to send.
  bool get canSend =>
      email.trim().isNotEmpty &&
      (step == EmailStep.code || password.isNotEmpty);

  EmailForm _with({
    String? email,
    String? password,
    EmailStep? step,
    EmailProblem? problem,
    bool clearProblem = false,
    int? tries,
    DateTime? waitUntil,
    bool clearWait = false,
    bool? working,
  }) => EmailForm(
    email: email ?? this.email,
    password: password ?? this.password,
    step: step ?? this.step,
    problem: clearProblem ? null : problem ?? this.problem,
    tries: tries ?? this.tries,
    waitUntil: clearWait ? null : waitUntil ?? this.waitUntil,
    working: working ?? this.working,
  );

  EmailForm withEmail(String typed) => _with(email: typed);

  /// A new password clears its error: it is about the one before.
  EmailForm withPassword(String typed) => _with(
    password: typed,
    clearProblem: problem == EmailProblem.wrongPassword,
  );

  EmailForm withoutProblem() => _with(clearProblem: true);

  /// The password step, for the reviewer's address.
  EmailForm toPassword() => _with(step: EmailStep.password, clearProblem: true);

  /// Back to sending a code: the address isn't the reviewer's any more.
  EmailForm toCode() => EmailForm(
    email: email,
    tries: tries,
    waitUntil: waitUntil,
    problem: problem == EmailProblem.wrongPassword ? null : problem,
  );

  EmailForm refused(EmailProblem why) =>
      _with(problem: why, tries: tries + 1, working: false);

  EmailForm limitedUntil(DateTime until) => _with(
    waitUntil: until,
    clearProblem: true,
    tries: tries + 1,
    working: false,
  );

  EmailForm startedWork() => _with(working: true, clearProblem: true);

  EmailForm idle() => _with(working: false);
}

/// What came of the main button, for the screen to act on.
sealed class EmailOutcome {
  const EmailOutcome();
}

/// A code is on its way: Check your email is next.
class CodeOnItsWay extends EmailOutcome {
  const CodeOnItsWay(this.sent);

  final CodeSent sent;
}

/// The server couldn't be reached, or failed: a problem toast says so,
/// and its Retry tries the same step again.
class EmailUnreached extends EmailOutcome {
  const EmailUnreached(this.step);

  final EmailStep step;
}
