// Your profile's form state: when it checks, what it saves, and how a save
// ends, on the fake profiles and a fixed clock.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/profile/profile_checks.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:rounds/features/profile/profile_form.dart';
import 'package:rounds/features/profile/profile_repository.dart';

import '../../support/fake_clock.dart';
import '../../support/fake_profile_repository.dart';

const personId = 'taylor';

({ProfileForm form, FakeProfileRepository profiles}) newForm({
  int? limit = 40,
  String? signedIn = personId,
}) {
  final profiles = FakeProfileRepository();
  final form = ProfileForm(
    profiles: profiles,
    personId: () => signedIn,
    nameLimit: () => limit,
    clock: FakeClock(testToday),
  );
  addTearDown(form.dispose);
  return (form: form, profiles: profiles);
}

void fill(ProfileForm form, {String year = ''}) {
  form.name.text = ' Caleb ';
  form.pickMonth(3);
  form.day.text = '9';
  form.year.text = year;
}

void main() {
  test('typing alone checks nothing', () {
    final form = newForm().form;
    form.day.text = '45';
    form.dayChanged();
    form.year.text = '1850';
    form.yearChanged();
    expect(form.birthdayProblem, isNull);
  });

  test('leaving a typed field checks it; leaving an empty one doesn\'t', () {
    final form = newForm().form;
    form.nameLeft();
    form.dayLeft();
    expect(form.nameProblem, isNull);
    expect(form.birthdayProblem, isNull);

    form.day.text = '45';
    form.dayLeft();
    expect(form.birthdayProblem, BirthdayProblem.dayNotValid);
    expect(form.dayMarked, isTrue);
  });

  test('a change never brings a new error: an error stays while its '
      'problem does, and clears once it is fixed', () {
    final form = newForm().form;
    form.day.text = '45';
    form.dayLeft();
    form.day.text = '0';
    form.dayChanged();
    expect(form.birthdayProblem, BirthdayProblem.dayNotValid);
    expect(form.dayMarked, isTrue);

    // Emptied to retype it: no "add the day" on a keystroke.
    form.day.text = '';
    form.dayChanged();
    expect(form.birthdayProblem, isNull);
    expect(form.dayMarked, isFalse);
    form.day.text = '4';
    form.dayChanged();
    expect(form.birthdayProblem, isNull);

    // Leaving the field is where a new problem is found.
    form.day.text = '32';
    form.dayChanged();
    expect(form.birthdayProblem, isNull);
    form.dayLeft();
    expect(form.birthdayProblem, BirthdayProblem.dayNotValid);
  });

  test('a day typed under "add the day" clears it, and what is wrong with '
      'that day waits for leaving it', () {
    final form = newForm().form;
    form.pickMonth(2);
    form.year.text = '2001';
    form.check();
    expect(form.birthdayProblem, BirthdayProblem.dayMissing);
    form.day.text = '29';
    form.dayChanged();
    expect(form.birthdayProblem, isNull);
    form.dayLeft();
    expect(form.birthdayProblem, BirthdayProblem.dayNotInYear);
  });

  test('a pick keeps a day\'s problem that is still there', () {
    final form = newForm().form;
    form.day.text = '45';
    form.dayLeft();
    form.pickMonth(4);
    expect(form.birthdayProblem, BirthdayProblem.dayNotValid);
  });

  test('a year edited through one that can\'t be a birth year brings no new '
      'error until it is left', () {
    final form = newForm().form;
    form.pickMonth(2);
    form.day.text = '29';
    form.year.text = '2001';
    form.yearLeft();
    expect(form.birthdayProblem, BirthdayProblem.dayNotInYear);

    form.year.text = '200';
    form.yearChanged();
    expect(form.birthdayProblem, isNull, reason: 'February 29 has no year');
    expect(form.yearMarked, isFalse);
    form.yearLeft();
    expect(form.birthdayProblem, BirthdayProblem.yearNotPlausible);

    form.year.text = '205';
    form.yearChanged();
    expect(form.birthdayProblem, BirthdayProblem.yearNotPlausible);
    form.year.text = '';
    form.yearChanged();
    expect(form.birthdayProblem, isNull, reason: 'the year is optional');
  });

  test('after a failed check, picking the month clears only the month: the '
      'day\'s own problem comes next, and nothing new', () {
    final form = newForm().form;
    form.check();
    expect(form.birthdayProblem, BirthdayProblem.monthMissing);
    form.pickMonth(3);
    expect(form.monthMarked, isFalse);
    expect(form.birthdayProblem, BirthdayProblem.dayMissing);
    form.day.text = '31';
    form.dayChanged();
    expect(form.birthdayProblem, isNull);
    form.pickMonth(4);
    expect(form.birthdayProblem, isNull, reason: 'a pick finds nothing new');
    form.dayLeft();
    expect(form.birthdayProblem, BirthdayProblem.dayNotInMonth);
  });

  test('picking a month clears its error, and re-checks a day that shows '
      'one', () {
    final form = newForm().form;
    form.day.text = '31';
    form.pickMonth(4);
    expect(form.birthdayProblem, isNull, reason: 'the day had no error yet');
    form.dayLeft();
    expect(form.birthdayProblem, BirthdayProblem.dayNotInMonth);
    form.pickMonth(5);
    expect(form.birthdayProblem, isNull);
  });

  test('leaving the year checks February 29 against it', () {
    final form = newForm().form;
    form.pickMonth(2);
    form.day.text = '29';
    form.dayLeft();
    form.year.text = '2001';
    form.yearLeft();
    expect(form.birthdayProblem, BirthdayProblem.dayNotInYear);
    expect(form.dayMarked, isTrue);
    expect(form.yearMarked, isTrue);
    form.year.text = '2004';
    form.yearChanged();
    expect(form.birthdayProblem, isNull);
    expect(form.yearMarked, isFalse);
  });

  test('the latest birth year is this year on the clock', () {
    final form = newForm().form;
    expect(form.latestYear, testToday.year);
    form.year.text = '${testToday.year + 1}';
    form.yearLeft();
    expect(form.birthdayProblem, BirthdayProblem.yearNotPlausible);
  });

  test('check marks everything wrong and counts the try', () {
    final form = newForm().form;
    expect(form.check(), isNull);
    expect(form.nameProblem, NameProblem.missing);
    expect(form.birthdayProblem, BirthdayProblem.monthMissing);
    expect(form.monthMarked, isTrue);
    expect(form.dayMarked, isTrue);
    expect(form.yearMarked, isFalse);
    expect(form.nameTries, 1);
    expect(form.birthdayTries, 1);
    form.check();
    expect(form.nameTries, 2);
    expect(form.birthdayTries, 2);
  });

  test('a name over the limit is caught at check', () {
    final form = newForm(limit: 5).form;
    fill(form);
    form.name.text = 'Christopher';
    expect(form.check(), isNull);
    expect(form.nameProblem, NameProblem.tooLong);
  });

  test('check returns the trimmed draft, the year only when typed', () {
    final form = newForm().form;
    fill(form);
    expect(
      form.check(),
      ProfileDraft(firstName: 'Caleb', birthMonth: 3, birthDay: 9),
    );
    form.year.text = '1990';
    expect(form.check()?.birthYear, 1990);
  });

  test('save saves through the repository for the signed-in person', () async {
    final (:form, :profiles) = newForm();
    fill(form);
    final outcome = await form.save(form.check()!);
    expect(outcome, ContinueOutcome.saved);
    expect(profiles.saved.single.personId, personId);
    expect(profiles.saved.single.profile.firstName, 'Caleb');
  });

  test('while it saves it says so, and a second save waits its turn', () async {
    final (:form, :profiles) = newForm();
    fill(form);
    final draft = form.check()!;
    profiles.hold = Completer<void>();
    final first = form.save(draft);
    expect(form.saving, isTrue);
    expect(await form.save(draft), ContinueOutcome.busy);
    profiles.hold!.complete();
    expect(await first, ContinueOutcome.saved);
    expect(form.saving, isFalse);
    expect(profiles.saved, hasLength(1));
  });

  test('a refused name marks the name; anything else is unreachable, and '
      'nothing typed is lost', () async {
    final (:form, :profiles) = newForm();
    fill(form, year: '1990');
    final draft = form.check()!;

    profiles.saveFailure = const ProfileSaveFailure(ProfileSaveProblem.refused);
    expect(await form.save(draft), ContinueOutcome.nameRefused);
    expect(form.nameProblem, NameProblem.refused);
    expect(form.nameTries, 1);
    form.nameLeft();
    expect(
      form.nameProblem,
      NameProblem.refused,
      reason: 'tapping in and out changes nothing',
    );
    expect(form.check(), isNull, reason: 'the same name would be refused');
    expect(form.nameProblem, NameProblem.refused);
    expect(form.nameTries, 2);
    form.nameChanged();
    expect(form.nameProblem, isNull, reason: 'a change clears it');

    profiles.saveFailure = const ProfileSaveFailure(
      ProfileSaveProblem.unreachable,
    );
    expect(await form.save(draft), ContinueOutcome.unreachable);
    expect(form.name.text, ' Caleb ');
    expect(form.month, 3);
    expect(form.day.text, '9');
    expect(form.year.text, '1990');
    expect(form.saving, isFalse);
  });

  test('with nobody signed in there is nothing to save', () async {
    final (:form, :profiles) = newForm(signedIn: null);
    fill(form);
    expect(await form.save(form.check()!), ContinueOutcome.incomplete);
    expect(profiles.saved, isEmpty);
  });
}
