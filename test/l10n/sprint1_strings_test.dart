// The words Sprint 1's screens show: the approved wording in
// docs/sprints/sprint-1.md word for word, the board copy that carries
// numbers, names and dates, and the plural forms.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/core/config/app_config.dart';

import '../support/app_harness.dart' show strings;

/// The strings file writes ’ where the sprint note writes '.
String plain(String words) => words.replaceAll('’', "'");

void main() {
  // The app loads the date names with the Material localizations; a plain
  // test loads them itself.
  setUpAll(() => initializeDateFormatting('en'));

  final note = File('docs/sprints/sprint-1.md').readAsStringSync();

  test('the approved wording, word for word', () {
    final approved = <String, String>{
      'Type the code a friend sent you.': strings.joinCardNote,
      'Anyone with the code joins The Usuals.': strings.inviteNote(
        'The Usuals',
      ),
      'Send them the group code.': strings.homeNewInviteNote,
      'That code has expired. Ask for a new one.': strings.joinCodeExpired,
      "Couldn't refresh. Check your connection and pull again.":
          strings.refreshFailed,
      'Join The Usuals on ${AppConfig.appName} with the code K7Q2XM.': strings
          .inviteShareMessage('The Usuals', AppConfig.appName, 'K7Q2XM'),
    };
    for (final entry in approved.entries) {
      expect(plain(entry.value), entry.key);
      expect(note, contains(entry.key), reason: 'still the approved line');
    }
  });

  test('the board lines that carry a name', () {
    expect(plain(strings.homeNewYoureIn('The Usuals')), "You're in The Usuals");
    expect(strings.joinCreateGroup('The Usuals'), 'Create The Usuals');
    expect(
      plain(strings.joinCodeNotFound),
      "That code didn't work. Check it with whoever sent it.",
    );
  });

  test('the member line: just you, or how many', () {
    expect(strings.crewMemberCount(1), 'Just you so far');
    expect(strings.crewMemberCount(2), '2 members');
    expect(strings.crewMemberCount(8), '8 members');
    expect(strings.homeNewJustYou, 'Just you so far');
  });

  test('friends joined, one and more', () {
    expect(strings.homeNewFriendsJoined(1), '1 friend joined');
    expect(strings.homeNewFriendsJoined(3), '3 friends joined');
  });

  test('who is in, by how many joined', () {
    expect(strings.homeNewJoinedOne('Sam'), 'Sam is in.');
    expect(strings.homeNewJoinedTwo('Priya', 'Sam'), 'Priya and Sam are in.');
    expect(
      strings.homeNewJoinedThree('Priya', 'Sam', 'Jordan'),
      'Priya, Sam and Jordan are in.',
    );
    expect(
      strings.homeNewJoinedMore('Priya', 'Sam', 'Jordan', 2),
      'Priya, Sam, Jordan and 2 more are in.',
    );
  });

  test('dates in the phone\'s language: a birthday has no year', () {
    expect(strings.crewBirthday(DateTime(2000, 3, 9)), 'Birthday Mar 9');
    expect(strings.crewBirthday(DateTime(2000, 2, 29)), 'Birthday Feb 29');
    expect(
      strings.inviteWorksUntil(DateTime(2026, 12, 5, 11, 35)),
      'Works until Sat, Dec 5.',
    );
  });

  test('the step dots and the errors with numbers', () {
    expect(strings.stepDotsLabel(1, 2), 'Step 1 of 2');
    expect(strings.stepDotsLabel(2, 2), 'Step 2 of 2');
    expect(strings.profileFirstNameTooLong(40), 'Keep it to 40 characters.');
    expect(strings.joinGroupNameTooLong(40), 'Keep it to 40 characters.');
    expect(
      strings.profileDayNotInMonth('April', 30),
      'April only has 30 days.',
    );
    expect(strings.profileDayNotValid(31), 'Use a day from 1 to 31.');
    expect(
      plain(strings.joinStartFailed('The Usuals')),
      "Couldn't create The Usuals. Check your connection and try again.",
    );
    expect(
      strings.profileYearNotPlausible(1900, 2026),
      'Use a year from 1900 to 2026, or leave it off.',
      reason: 'years are never written with a thousands comma',
    );
    expect(
      plain(strings.profileDayNotInYear(2001)),
      "2001 isn't a leap year, so February ends on the 28th.",
    );
  });
}
