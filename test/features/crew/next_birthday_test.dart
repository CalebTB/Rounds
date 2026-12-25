// Birthdays within the month (Caleb, Dec 2: Sprint 9's phone finding 8):
// the Events tab and Home's Coming up show each birthday from today to 30
// days on, inclusive, on this phone's calendar; Crew's Birthdays still
// shows the next three, however far.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/crew/next_birthday.dart';

CrewMember born(String name, int month, int day, [int order = 1]) => CrewMember(
  id: name.toLowerCase(),
  firstName: name,
  birthMonth: month,
  birthDay: day,
  role: order == 0 ? CrewRole.owner : CrewRole.member,
  joinedAt: DateTime.utc(2026, 11, 1),
  joinOrder: order,
);

List<String> names(List<UpcomingBirthday> birthdays) => [
  for (final birthday in birthdays) birthday.member.firstName,
];

void main() {
  const today = CalendarDay(2026, 11, 28);

  test('the window is 30 days', () {
    expect(birthdaySoonDays, 30);
  });

  test('today and day 30 are in; day 31 is out', () {
    final members = [
      born('Today', 11, 28, 0),
      born('Thirty', 12, 28),
      born('ThirtyOne', 12, 29),
    ];
    final soon = birthdaysSoon(members, today: today);
    expect(names(soon), ['Today', 'Thirty']);
    expect([for (final b in soon) b.next.daysAway], [0, 30]);
  });

  test('yesterday\'s birthday is a year away, so out', () {
    expect(
      birthdaysSoon([born('Yesterday', 11, 27, 0)], today: today),
      isEmpty,
    );
  });

  test('across a year end: on Dec 20, Jan 19 is in and Jan 20 out, each in '
      'next year', () {
    const dec20 = CalendarDay(2026, 12, 20);
    final soon = birthdaysSoon([
      born('Jan20', 1, 20, 0),
      born('Jan19', 1, 19),
    ], today: dec20);
    expect(names(soon), ['Jan19']);
    expect(soon.single.next.day, const CalendarDay(2027, 1, 19));
    expect(soon.single.next.daysAway, 30);
  });

  test('soonest first, two on one day by name, everyone counted', () {
    final soon = birthdaysSoon([
      born('Riley', 12, 5, 0),
      born('Alex', 12, 5),
      born('Sam', 12, 1),
      born('Jordan', 12, 15),
    ], today: today);
    expect(names(soon), ['Sam', 'Alex', 'Riley', 'Jordan']);
  });

  test('Crew\'s next three are unchanged: however far', () {
    final members = [
      born('Sam', 1, 10, 0),
      born('Jordan', 2, 11),
      born('Alex', 3, 12),
      born('Riley', 4, 13),
    ];
    expect(birthdaysSoon(members, today: today), isEmpty);
    final next = upcomingBirthdays(members, today: today);
    expect(names(next), ['Sam', 'Jordan', 'Alex']);
    expect(next.first.next.daysAway, 43);
  });

  test('someone with no birthday yet is in no list (Sprint 18): a profile '
      'made on the website', () {
    final members = [
      born('Soon', 12, 1, 0),
      born('Web', 0, 0),
      born('Later', 3, 9),
    ];
    expect(members[1].hasBirthday, isFalse);
    expect(names(upcomingBirthdays(members, today: today)), ['Soon', 'Later']);
    expect(names(birthdaysSoon(members, today: today)), ['Soon']);
    expect(upcomingBirthdays([members[1]], today: today), isEmpty);
  });
}
