import '../../core/clock/calendar_day.dart';
import '../../l10n/generated/app_localizations.dart';
import 'expense_event_choice.dart';

/// An event's line in the Which event? sheet (MvpExpenseEvent): when it
/// is, then how many are going, or went: "This Saturday · 6 going", "2
/// weeks ago · 4 went".
String expenseEventLine(
  AppLocalizations strings,
  ExpenseEventChoice choice, {
  required CalendarDay today,
  required int firstWeekday,
}) {
  final count = choice.goingIds.length;
  final people = choice.past
      ? strings.expenseFormWent(count)
      : strings.expenseFormGoing(count);
  final day = choice.day;
  if (day == null) return people;
  return strings.expenseFormEventLine(
    expenseEventWhen(strings, day, today: today, firstWeekday: firstWeekday),
    people,
  );
}

/// When [day] is, from [today], as the sheet says it: "Today",
/// "Tomorrow", "This Saturday" later this week, "Next Thursday" next week,
/// then the date; and back, "Yesterday", "3 days ago", "Last week", "2
/// weeks ago", "Last month", then the date.
///
/// Weeks are the phone's: [firstWeekday] is the day they start on, as
/// `DateTime.monday` to `DateTime.sunday`. With today Friday, Nov 27 and
/// weeks starting Sunday, Saturday the 28th is "This Saturday" and
/// Thursday, Dec 3 is "Next Thursday", as the board says them.
String expenseEventWhen(
  AppLocalizations strings,
  CalendarDay day, {
  required CalendarDay today,
  required int firstWeekday,
}) {
  final ahead = today.daysUntil(day);
  if (ahead == 0) return strings.expenseFormWhenToday;
  if (ahead == 1) return strings.expenseFormWhenTomorrow;
  if (ahead > 1) {
    final weeks =
        _weekStart(today, firstWeekday).daysUntil(day) ~/ DateTime.daysPerWeek;
    if (weeks == 0) return strings.expenseFormWhenThis(day.toDateTime());
    if (weeks == 1) return strings.expenseFormWhenNext(day.toDateTime());
    return _date(strings, day, today);
  }
  final ago = -ahead;
  if (ago == 1) return strings.expenseFormWhenYesterday;
  if (ago < DateTime.daysPerWeek) return strings.expenseFormWhenDaysAgo(ago);
  if (ago < DateTime.daysPerWeek * 2) return strings.expenseFormWhenLastWeek;
  // "2 weeks ago" up to four; then the calendar month before this one.
  if (ago < DateTime.daysPerWeek * 5) {
    return strings.expenseFormWhenWeeksAgo(ago ~/ DateTime.daysPerWeek);
  }
  final lastMonth = today.month == DateTime.january
      ? (today.year - 1, DateTime.december)
      : (today.year, today.month - 1);
  if ((day.year, day.month) == lastMonth) {
    return strings.expenseFormWhenLastMonth;
  }
  return _date(strings, day, today);
}

String _date(AppLocalizations strings, CalendarDay day, CalendarDay today) =>
    day.year == today.year
    ? strings.expenseFormWhenDate(day.toDateTime())
    : strings.expenseFormWhenDateYear(day.toDateTime());

/// The first day of [today]'s week, when weeks start on [firstWeekday].
CalendarDay _weekStart(CalendarDay today, int firstWeekday) {
  final back =
      (today.toDateTime().weekday - firstWeekday) % DateTime.daysPerWeek;
  final start = today.toDateTime().subtract(Duration(days: back));
  return CalendarDay.of(start);
}
