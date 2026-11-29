// A calendar day: an all-day event's `starts_on`, with no time zone, read
// and written as Postgres writes a date.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';

void main() {
  test('reads and writes yyyy-MM-dd', () {
    final day = CalendarDay.parse('2026-12-05');
    expect(day, const CalendarDay(2026, 12, 5));
    expect(day.isoDate, '2026-12-05');
    expect(const CalendarDay(987, 3, 9).isoDate, '0987-03-09');
    expect(CalendarDay.parse(day.isoDate), day);
  });

  test('refuses anything else, and a day the calendar doesn\'t have', () {
    for (final text in [
      '2026-12-5',
      '2026/12/05',
      '2026-12-05T00:00:00Z',
      '',
      '2026-02-29',
      '2026-13-01',
      '2026-04-31',
    ]) {
      expect(
        () => CalendarDay.parse(text),
        throwsFormatException,
        reason: text,
      );
    }
    expect(CalendarDay.parse('2028-02-29'), const CalendarDay(2028, 2, 29));
  });

  test('two of the same day are equal, and they sort by the calendar', () {
    expect(CalendarDay.parse('2026-12-05'), const CalendarDay(2026, 12, 5));
    expect(
      CalendarDay.parse('2026-12-05').hashCode,
      const CalendarDay(2026, 12, 5).hashCode,
    );
    final days = [
      const CalendarDay(2027, 1, 1),
      const CalendarDay(2026, 12, 5),
      const CalendarDay(2026, 11, 28),
      const CalendarDay(2026, 12, 4),
    ]..sort();
    expect(days.map((day) => day.isoDate), [
      '2026-11-28',
      '2026-12-04',
      '2026-12-05',
      '2027-01-01',
    ]);
    expect(
      const CalendarDay(2026, 11, 27).isBefore(const CalendarDay(2026, 11, 28)),
      isTrue,
    );
    expect(
      const CalendarDay(2026, 11, 28).isAfter(const CalendarDay(2026, 11, 28)),
      isFalse,
    );
  });

  test('counts the days to another, across a month and a clock change', () {
    const today = CalendarDay(2026, 11, 28);
    expect(today.daysUntil(today), 0);
    expect(today.daysUntil(const CalendarDay(2026, 12, 5)), 7);
    expect(today.daysUntil(const CalendarDay(2026, 11, 27)), -1);
    // US clocks went back on Nov 1: still one day each.
    expect(
      const CalendarDay(2026, 10, 31).daysUntil(const CalendarDay(2026, 11, 2)),
      2,
    );
  });

  test('takes its fields from a wall-clock reading, and gives them back '
      'for formatting', () {
    expect(
      CalendarDay.of(DateTime.utc(2026, 12, 5, 21, 30)),
      const CalendarDay(2026, 12, 5),
    );
    final forFormatting = const CalendarDay(2026, 11, 28).toDateTime();
    expect(forFormatting.weekday, DateTime.saturday);
    expect(
      [forFormatting.year, forFormatting.month, forFormatting.day],
      [2026, 11, 28],
    );
  });
}
