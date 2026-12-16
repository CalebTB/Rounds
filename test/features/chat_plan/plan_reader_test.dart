import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/chat_plan/plan_reader.dart';

import '../../support/fake_time_zone.dart';

/// Chat piece 4, Done when 6: the plan reader on example messages. Each
/// gives the expected name, days, time, amount and item.
///
/// The phone is in Central, on Wednesday, December 16, 2026, at 3 PM.
void main() {
  const zone = FakeTimeZone.central;
  final now = zone.momentAt(
    const CalendarDay(2026, 12, 16),
    const ClockTime(15, 0),
  );
  PlanReading read(String text) => PlanReader.read(text, now, zone);

  CalendarDay dec(int day) => CalendarDay(2026, 12, day);
  ClockTime at(int hour, [int minute = 0]) => ClockTime(hour, minute);

  // Every example: the message, then what it should read as.
  final examples = <String, PlanReading>{
    // From the boards and the plan's Done when lines.
    "I'll bring chips": const PlanReading(bringItem: 'Chips'),
    'I paid \$40 for ice and drinks': const PlanReading(
      name: 'Ice and drinks',
      amountCents: 4000,
    ),
    'Leftovers lunch Sunday at 1?': PlanReading(
      name: 'Leftovers lunch',
      days: [dec(20)],
      time: at(13),
    ),
    'Same again next month?': const PlanReading(name: 'Same again next month'),
    'Game night, Fri or Sat?': PlanReading(
      name: 'Game night',
      days: [dec(18), dec(19)],
    ),
    'Can someone grab ice?': const PlanReading(bringItem: 'Ice'),
    "Grabbed ice and drinks, \$40. I'll bring chips too": const PlanReading(
      name: 'Ice and drinks',
      amountCents: 4000,
      bringItem: 'Chips',
    ),

    // Days by name, short and long, and which week.
    'Bowling Friday?': PlanReading(name: 'Bowling', days: [dec(18)]),
    'Brunch on Saturday': PlanReading(name: 'Brunch', days: [dec(19)]),
    'Movie Thurs': PlanReading(name: 'Movie', days: [dec(17)]),
    'Trivia Tues at 8': PlanReading(
      name: 'Trivia',
      days: [dec(22)],
      time: at(20),
    ),
    // Today is Wednesday: still to come at 7 PM, gone by 1 PM.
    'Pizza Wednesday at 7': PlanReading(
      name: 'Pizza',
      days: [dec(16)],
      time: at(19),
    ),
    'Pizza Wednesday at 1': PlanReading(
      name: 'Pizza',
      days: [dec(23)],
      time: at(13),
    ),
    'Hike next Sunday morning?': PlanReading(
      name: 'Hike morning',
      days: [dec(20)],
    ),
    // "next week" moves the weekdays into next week, Monday to Sunday
    // (Caleb, Dec 15); on its own it names no day.
    'Bowling next week? Thursday or Friday': PlanReading(
      name: 'Bowling',
      days: [dec(24), dec(25)],
    ),
    'Dinner Friday next week': PlanReading(name: 'Dinner', days: [dec(25)]),
    'Lunch next week?': const PlanReading(name: 'Lunch next week'),
    'Mon, Tue or Wed for the gift swap?': PlanReading(
      name: 'Gift swap',
      days: [dec(16), dec(21), dec(22)],
    ),
    // "sat", "sun" and "wed" in lower case are words, not days.
    'I sat in the sun all day': const PlanReading(
      name: 'I sat in the sun all day',
    ),

    // Today, tonight and tomorrow.
    'Drinks tonight?': PlanReading(name: 'Drinks', days: [dec(16)]),
    'Tacos tonight at 8': PlanReading(
      name: 'Tacos',
      days: [dec(16)],
      time: at(20),
    ),
    'Coffee tomorrow at 10am': PlanReading(
      name: 'Coffee',
      days: [dec(17)],
      time: at(10),
    ),
    'Ski trip tmrw': PlanReading(name: 'Ski trip', days: [dec(17)]),
    'Today or tomorrow for the walk?': PlanReading(
      name: 'Walk',
      days: [dec(16), dec(17)],
    ),

    // Dates, written out and as numbers, this year and next.
    'Ugly sweater party Dec 20': PlanReading(
      name: 'Ugly sweater party',
      days: [dec(20)],
    ),
    'Cookie swap on December 23rd at 6:30': PlanReading(
      name: 'Cookie swap',
      days: [dec(23)],
      time: at(18, 30),
    ),
    'NYE at mine, 31 Dec': PlanReading(name: 'NYE at mine', days: [dec(31)]),
    'Reunion 1/9?': const PlanReading(
      name: 'Reunion',
      days: [CalendarDay(2027, 1, 9)],
    ),
    'Lake house 7/4/2027': const PlanReading(
      name: 'Lake house',
      days: [CalendarDay(2027, 7, 4)],
    ),
    // December 1 has passed, so it is next year's.
    'Party Dec 1': const PlanReading(
      name: 'Party',
      days: [CalendarDay(2027, 12, 1)],
    ),
    'Dinner the 20th of December or the 22nd of December': PlanReading(
      name: 'Dinner',
      days: [dec(20), dec(22)],
    ),

    // Times, with and without AM or PM.
    'Dinner at 7pm': PlanReading(name: 'Dinner', time: at(19)),
    'Dinner at 7:30 PM': PlanReading(name: 'Dinner', time: at(19, 30)),
    'Breakfast 9 a.m.': PlanReading(name: 'Breakfast', time: at(9)),
    'Run at 6am Saturday': PlanReading(
      name: 'Run',
      days: [dec(19)],
      time: at(6),
    ),
    'Lunch at noon Friday': PlanReading(
      name: 'Lunch',
      days: [dec(18)],
      time: at(12),
    ),
    'Countdown at midnight': PlanReading(
      name: 'Countdown',
      time: ClockTime.midnight,
    ),
    'Game at 12': PlanReading(name: 'Game', time: at(12)),
    'Practice 19:00 Thu': PlanReading(
      name: 'Practice',
      days: [dec(17)],
      time: at(19),
    ),
    'Karaoke @ 9': PlanReading(name: 'Karaoke', time: at(21)),
    'Movie at 8 o\'clock': PlanReading(name: 'Movie', time: at(20)),
    // A number alone, or a count of people, isn't a time.
    'Table for 8 people': const PlanReading(name: 'Table for 8 people'),

    // Amounts, with and without cents.
    'Tickets were \$25.50 each': const PlanReading(
      name: 'Tickets were each',
      amountCents: 2550,
    ),
    'Spent 60 bucks on gas': const PlanReading(name: 'Gas', amountCents: 6000),
    'Cabin was \$1,200 total': const PlanReading(
      name: 'Cabin was total',
      amountCents: 120000,
    ),
    'Pizza came to 32 dollars': const PlanReading(
      name: 'Pizza came to',
      amountCents: 3200,
    ),
    'I paid \$18.5 for the cake': const PlanReading(
      name: 'The cake',
      amountCents: 1850,
    ),

    // Bringing, in its ways.
    'I can bring rolls': const PlanReading(bringItem: 'Rolls'),
    'bringing pie and ice cream': const PlanReading(bringItem: 'Pie'),
    // A message about bringing something names no plan.
    'I will bring the folding chairs, see you there': const PlanReading(
      bringItem: 'Folding chairs',
    ),
    "I'll bring it": const PlanReading(name: "I'll bring it"),
    'Who can get cups?': const PlanReading(bringItem: 'Cups'),
    "Let's grab dinner Friday": PlanReading(
      name: 'Grab dinner',
      days: [dec(18)],
    ),
    'I’ll bring dip tomorrow': PlanReading(bringItem: 'Dip', days: [dec(17)]),

    // Nothing to find.
    '': PlanReading.nothing,
    'ok': PlanReading.nothing,
    '\u{1F602}\u{1F602}': PlanReading.nothing,
    'See you all soon!': const PlanReading(name: 'See you all soon'),
  };

  test('reads at least 40 example messages', () {
    expect(examples.length, greaterThanOrEqualTo(40));
  });

  for (final MapEntry(key: text, value: expected) in examples.entries) {
    test('reads "$text"', () => expect(read(text), expected));
  }

  test('one day is for an event, two or more for a date poll', () {
    expect(read('Bowling Friday?').manyDays, isFalse);
    expect(read('Game night, Fri or Sat?').manyDays, isTrue);
  });

  test('reads the day on the phone\'s calendar, not UTC', () {
    // 11 PM Wednesday in Central is already Thursday in UTC.
    final late = zone.momentAt(dec(16), const ClockTime(23, 0));
    expect(PlanReader.read('Drinks tonight', late, zone).days, [dec(16)]);
  });
}
