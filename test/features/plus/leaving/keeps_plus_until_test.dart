// The day in "The Usuals keeps Rounds+ until Jan 9" (plus-1 Part D).
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/plus/leaving/keeps_plus_until.dart';

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  String words(CalendarDay until, CalendarDay today) =>
      keepsPlusUntil(until, today: today, locale: 'en');

  test('this year, and early next year, read without the year', () {
    const today = CalendarDay(2026, 11, 28);
    expect(words(const CalendarDay(2026, 12, 9), today), 'Dec 9');
    expect(words(const CalendarDay(2027, 1, 9), today), 'Jan 9');
    expect(words(const CalendarDay(2027, 11, 27), today), 'Nov 27');
  });

  test('a year from today or more has its year, or it would read as today', () {
    const today = CalendarDay(2026, 11, 28);
    expect(words(const CalendarDay(2027, 11, 28), today), 'Nov 28, 2027');
    expect(words(const CalendarDay(2027, 12, 1), today), 'Dec 1, 2027');
  });

  test('from Feb 29', () {
    const today = CalendarDay(2028, 2, 29);
    expect(words(const CalendarDay(2029, 2, 28), today), 'Feb 28');
    expect(words(const CalendarDay(2029, 3, 1), today), 'Mar 1, 2029');
  });
}
