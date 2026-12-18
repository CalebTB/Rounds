import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import 'crew_group.dart';
import 'name_sort_key.dart';

/// When a birthday next comes round: today or later, on the phone's own
/// calendar. A birthday is a month and a day with no year and no zone, so
/// each phone counts down to it on its own calendar (the spec). Feb 29
/// falls on Feb 28 in a year without one.
@immutable
class NextBirthday {
  const NextBirthday({required this.day, required this.daysAway});

  /// The next birthday of [month] and [day], from [today].
  factory NextBirthday.of({
    required int month,
    required int day,
    required CalendarDay today,
  }) {
    var next = _inYear(today.year, month, day);
    if (next.isBefore(today)) next = _inYear(today.year + 1, month, day);
    return NextBirthday(day: next, daysAway: today.daysUntil(next));
  }

  /// The day it lands on. Its year is only for the weekday: never show it.
  final CalendarDay day;

  /// 0 today, 1 tomorrow.
  final int daysAway;

  static CalendarDay _inYear(int year, int month, int day) {
    final leap = year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);
    return month == 2 && day == 29 && !leap
        ? CalendarDay(year, 2, 28)
        : CalendarDay(year, month, day);
  }

  @override
  bool operator ==(Object other) =>
      other is NextBirthday && other.day == day && other.daysAway == daysAway;

  @override
  int get hashCode => Object.hash(day, daysAway);

  @override
  String toString() => 'NextBirthday($day, in $daysAway days)';
}

/// One member's next birthday.
typedef UpcomingBirthday = ({CrewMember member, NextBirthday next});

/// The [count] soonest birthdays among [members] from [today], soonest
/// first; two on the same day go by name. Everyone with a birthday
/// counts, you included: leave someone out by not passing them. Someone
/// with none yet (`CrewMember.hasBirthday`, Sprint 18) is left out.
List<UpcomingBirthday> upcomingBirthdays(
  Iterable<CrewMember> members, {
  required CalendarDay today,
  int count = 3,
}) {
  final all = [
    for (final member in members)
      if (member.hasBirthday)
        (
          member: member,
          next: NextBirthday.of(
            month: member.birthMonth,
            day: member.birthDay,
            today: today,
          ),
        ),
  ];
  all.sort((a, b) {
    final byDay = a.next.daysAway.compareTo(b.next.daysAway);
    if (byDay != 0) return byDay;
    return nameSortKey(
      a.member.firstName,
    ).compareTo(nameSortKey(b.member.firstName));
  });
  return all.take(count).toList();
}

/// How far ahead a birthday shows on the Events tab's Upcoming and in
/// Home's Coming up: today and the 30 days after it, on this phone's
/// calendar (Caleb, Dec 2: Sprint 9's phone finding 8). Crew's Birthdays
/// shows the next three however far (`upcomingBirthdays`).
const birthdaySoonDays = 30;

/// Every birthday among [members] from [today] to [birthdaySoonDays] days
/// on, inclusive, soonest first; two on the same day go by name. Everyone
/// counts, you included.
List<UpcomingBirthday> birthdaysSoon(
  Iterable<CrewMember> members, {
  required CalendarDay today,
}) => [
  for (final birthday in upcomingBirthdays(
    members,
    today: today,
    count: members.length,
  ))
    if (birthday.next.daysAway <= birthdaySoonDays) birthday,
];
