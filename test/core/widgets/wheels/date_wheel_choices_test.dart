// What the date wheel offers, and where a day not on offer settles
// (Sprint 1, decision 31).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/wheels/date_wheel_choices.dart';
import 'package:rounds/core/widgets/wheels/picked_date.dart';

import '../../../support/fake_clock.dart';

List<int> from(int first, int last) => [for (var n = first; n <= last; n++) n];

void main() {
  group('a birthday', () {
    const choices = DateWheelChoices.birthday(firstYear: 1900, lastYear: 2026);

    test('"No year" comes first, then every year in order', () {
      expect(choices.yearOptional, isTrue);
      expect(choices.years.first, isNull);
      expect(choices.years.skip(1), from(1900, 2026));
    });

    test('every month, and the days each has', () {
      expect(choices.monthsIn(null), from(1, 12));
      expect(choices.daysIn(1, null), from(1, 31));
      expect(choices.daysIn(4, null), from(1, 30));
      expect(choices.daysIn(12, 1990), from(1, 31));
    });

    test('February 29 with no year or in a leap year only', () {
      expect(choices.daysIn(2, null), from(1, 29));
      expect(choices.daysIn(2, 2000), from(1, 29));
      expect(choices.daysIn(2, 2024), from(1, 29));
      expect(choices.daysIn(2, 2001), from(1, 28));
      expect(choices.daysIn(2, 1900), from(1, 28));
    });

    test('a day past the month\'s end settles on its last day; the year '
        'stays off', () {
      expect(
        choices.settle(const PickedDate(month: 4, day: 31)),
        const PickedDate(month: 4, day: 30),
      );
      expect(
        choices.settle(const PickedDate(month: 2, day: 29, year: 2001)),
        const PickedDate(month: 2, day: 28, year: 2001),
      );
      expect(
        choices.settle(const PickedDate(month: 2, day: 29)),
        const PickedDate(month: 2, day: 29),
      );
      expect(
        choices.settle(const PickedDate(month: 5, day: 9, year: 1850)),
        const PickedDate(month: 5, day: 9, year: 1900),
      );
    });
  });

  group('an event\'s day', () {
    final choices = DateWheelChoices.event(today: testToday, yearsAhead: 5);

    test('needs a year: this one and five more', () {
      expect(choices.yearOptional, isFalse);
      expect(choices.years, from(2026, 2031));
    });

    test('nothing before today: this year from November, this month from '
        'the 28th', () {
      expect(choices.monthsIn(2026), from(11, 12));
      expect(choices.daysIn(11, 2026), from(28, 30));
      expect(choices.daysIn(12, 2026), from(1, 31));
      expect(choices.monthsIn(2027), from(1, 12));
      expect(choices.daysIn(11, 2027), from(1, 30));
      expect(choices.daysIn(2, 2028), from(1, 29));
    });

    test('a day before today settles on today; with no year, this year', () {
      expect(
        choices.settle(const PickedDate(month: 3, day: 3, year: 2026)),
        const PickedDate(month: 11, day: 28, year: 2026),
      );
      expect(
        choices.settle(const PickedDate(month: 11, day: 27, year: 2026)),
        const PickedDate(month: 11, day: 28, year: 2026),
      );
      expect(
        choices.settle(const PickedDate(month: 12, day: 25)),
        const PickedDate(month: 12, day: 25, year: 2026),
      );
      expect(
        choices.settle(const PickedDate(month: 6, day: 31, year: 2040)),
        const PickedDate(month: 6, day: 30, year: 2031),
      );
    });
  });
}
