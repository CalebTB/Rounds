// Your profile's checks agree with the server's on `profiles`: a first
// name with something in it, under app_config's limit in code points; a
// month; a day the month has, February 29 needing a leap year when a year
// is given; a year from 1900 to this year, or none.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/profile/profile_checks.dart';

void main() {
  group('first name', () {
    test('is trimmed before it is checked', () {
      expect(checkFirstName('   '), NameProblem.missing);
      expect(checkFirstName(''), NameProblem.missing);
      expect(checkFirstName('  Caleb  ', max: 5), isNull);
    });

    test('is counted in code points, as the server counts', () {
      expect(checkFirstName('Calebs', max: 5), NameProblem.tooLong);
      // A family emoji is five code points: three people and two joiners.
      expect(checkFirstName('👨‍👩‍👧', max: 4), NameProblem.tooLong);
      expect(checkFirstName('👨‍👩‍👧', max: 5), isNull);
    });

    test('has no maximum while the limit isn\'t known', () {
      expect(checkFirstName('C' * 200), isNull);
    });
  });

  test('the month is required', () {
    expect(checkMonth(null), BirthdayProblem.monthMissing);
    expect(checkMonth(3), isNull);
  });

  group('day', () {
    test('is required', () {
      expect(checkDay(''), BirthdayProblem.dayMissing);
    });

    test('0, 00 and more than 31 are never a day', () {
      for (final typed in ['0', '00', '32', '99']) {
        expect(checkDay(typed), BirthdayProblem.dayNotValid, reason: typed);
        expect(checkDay(typed, month: 4), BirthdayProblem.dayNotValid);
      }
      expect(checkDay('31'), isNull, reason: 'no month picked yet');
      expect(checkDay('07', month: 7), isNull);
    });

    test('must be in the month', () {
      expect(checkDay('31', month: 4), BirthdayProblem.dayNotInMonth);
      expect(checkDay('30', month: 4), isNull);
      expect(checkDay('30', month: 2), BirthdayProblem.dayNotInMonth);
      expect(checkDay('31', month: 12), isNull);
    });

    test('February 29 is a birthday, and needs a leap year when a year is '
        'given', () {
      expect(checkDay('29', month: 2), isNull);
      expect(checkDay('29', month: 2, year: 2000), isNull);
      expect(checkDay('29', month: 2, year: 1996), isNull);
      expect(
        checkDay('29', month: 2, year: 1900),
        BirthdayProblem.dayNotInYear,
      );
      expect(
        checkDay('29', month: 2, year: 2001),
        BirthdayProblem.dayNotInYear,
      );
      expect(checkDay('28', month: 2, year: 2001), isNull);
    });
  });

  group('year', () {
    test('is optional', () {
      expect(checkYear('', latest: 2026), isNull);
    });

    test('runs from 1900 to the latest year', () {
      expect(checkYear('1899', latest: 2026), BirthdayProblem.yearNotPlausible);
      expect(checkYear('1900', latest: 2026), isNull);
      expect(checkYear('2026', latest: 2026), isNull);
      expect(checkYear('2027', latest: 2026), BirthdayProblem.yearNotPlausible);
      expect(checkYear('0199', latest: 2026), BirthdayProblem.yearNotPlausible);
    });

    test('plausibleYear is the number only when it passes', () {
      expect(plausibleYear('1990', latest: 2026), 1990);
      expect(plausibleYear('1850', latest: 2026), isNull);
      expect(plausibleYear('', latest: 2026), isNull);
    });
  });

  test('each birthday problem marks its fields', () {
    expect(BirthdayProblem.monthMissing.marksMonth, isTrue);
    expect(BirthdayProblem.dayNotInMonth.marksDay, isTrue);
    expect(BirthdayProblem.dayNotInMonth.marksYear, isFalse);
    expect(BirthdayProblem.dayNotInYear.marksDay, isTrue);
    expect(BirthdayProblem.dayNotInYear.marksYear, isTrue);
    expect(BirthdayProblem.yearNotPlausible.marksYear, isTrue);
    expect(BirthdayProblem.yearNotPlausible.marksDay, isFalse);
  });
}
