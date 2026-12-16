import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_time.dart';
import 'plan_span.dart';

/// Finds the days a message names (Chat piece 4, Builds 2), on the
/// phone's calendar, where [today] is and its clock reads [now]:
///
/// - "today" and "tonight" are today, "tomorrow" (or "tmrw") the next day;
/// - a weekday, by name or short ("Friday", "Fri", "Thurs"), is the next
///   one to come; today counts unless [time] is given and has passed
///   (Decided). "this", "next" and "on" before it are read with it.
///   "Sat", "Sun" and "Wed" count only with a capital, since "sat",
///   "sun" and "wed" are words. With "next week" anywhere in the
///   message, a weekday is the one in next week, Monday to Sunday
///   ("Bowling next week? Thursday or Friday"; Caleb, Dec 15);
/// - a date ("Dec 20", "December 20th", "20 Dec", "12/20") is the next one
///   to come, this year or next, unless the year is written.
///
/// Returns each day once, earliest first, with every span read, and skips
/// what lies in [taken].
({List<CalendarDay> days, List<PlanSpan> spans}) findDays(
  String text, {
  required CalendarDay today,
  required ClockTime now,
  ClockTime? time,
  Iterable<PlanSpan> taken = const [],
}) {
  final days = <CalendarDay>{};
  final spans = <PlanSpan>[];
  void add(Match match, CalendarDay? day) {
    final span = spanOf(match);
    if (day == null || taken.any((t) => spansOverlap(t, span))) return;
    days.add(day);
    spans.add(span);
  }

  for (final match in _relative.allMatches(text)) {
    final word = match[1]!.toLowerCase();
    add(
      match,
      word.startsWith('to') && !word.startsWith('tom')
          ? today
          : _plus(today, 1),
    );
  }
  final nextWeek = _nextWeek.firstMatch(text);
  var weekdays = 0;
  for (final match in _weekday.allMatches(text)) {
    final written = match[2]!;
    final short = written.toLowerCase();
    if (_wordsToo.contains(short) && written[0] == short[0]) continue;
    final weekday = _weekdays[short.substring(0, 3)]!;
    weekdays++;
    add(
      match,
      nextWeek != null
          ? _inNextWeek(today, weekday)
          : _nextWeekday(today, weekday, now: now, time: time),
    );
  }
  // "next week" was read with its weekdays, so the name leaves it out.
  if (nextWeek != null && weekdays > 0) {
    final span = spanOf(nextWeek);
    if (!taken.any((t) => spansOverlap(t, span))) spans.add(span);
  }
  for (final match in _monthFirst.allMatches(text)) {
    add(match, _nextDate(today, _monthOf(match[1]!), int.parse(match[2]!)));
  }
  for (final match in _dayFirst.allMatches(text)) {
    add(match, _nextDate(today, _monthOf(match[2]!), int.parse(match[1]!)));
  }
  for (final match in _numeric.allMatches(text)) {
    final year = match[3];
    add(
      match,
      _nextDate(
        today,
        int.parse(match[1]!),
        int.parse(match[2]!),
        year: year == null
            ? null
            : int.parse(year) + (year.length == 2 ? 2000 : 0),
      ),
    );
  }
  return (days: days.toList()..sort(), spans: spans);
}

final _relative = RegExp(
  r'\b(today|tonight|tonite|tomorrow|tomorow|tmrw|tmr)\b',
  caseSensitive: false,
);

final _weekday = RegExp(
  r'\b(?:(this|next|on|on this|on next)\s+)?'
  r'(monday|tuesday|wednesday|thursday|friday|saturday|sunday|'
  r'mon|tues|tue|weds|wed|thurs|thur|thu|fri|sat|sun)\b\.?',
  caseSensitive: false,
);

/// "next week", which moves every weekday in the message into it.
final _nextWeek = RegExp(r'\bnext\s+week\b', caseSensitive: false);

/// Short weekdays that are also words, read only with a capital.
const _wordsToo = {'sat', 'sun', 'wed'};

const _weekdays = {
  'mon': DateTime.monday,
  'tue': DateTime.tuesday,
  'wed': DateTime.wednesday,
  'thu': DateTime.thursday,
  'fri': DateTime.friday,
  'sat': DateTime.saturday,
  'sun': DateTime.sunday,
};

const _month =
    r'(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|'
    r'aug(?:ust)?|sep(?:t(?:ember)?)?|oct(?:ober)?|nov(?:ember)?|'
    r'dec(?:ember)?)';

/// "Dec 20", "on December 20th".
final _monthFirst = RegExp(
  '\\b(?:on\\s+)?$_month\\.?\\s+(\\d{1,2})(?:st|nd|rd|th)?\\b',
  caseSensitive: false,
);

/// "20 Dec", "the 20th of December".
final _dayFirst = RegExp(
  '\\b(?:on\\s+)?(?:the\\s+)?(\\d{1,2})(?:st|nd|rd|th)?\\s+(?:of\\s+)?'
  '$_month\\b\\.?',
  caseSensitive: false,
);

/// "12/20", "12/20/26", "12/20/2026", month first.
final _numeric = RegExp(
  r'(?:\bon\s+)?(?<![\d/$.])(\d{1,2})/(\d{1,2})(?:/(\d{4}|\d{2}))?(?![\d/])',
  caseSensitive: false,
);

int _monthOf(String name) => switch (name.toLowerCase().substring(0, 3)) {
  'jan' => 1,
  'feb' => 2,
  'mar' => 3,
  'apr' => 4,
  'may' => 5,
  'jun' => 6,
  'jul' => 7,
  'aug' => 8,
  'sep' => 9,
  'oct' => 10,
  'nov' => 11,
  _ => 12,
};

CalendarDay _plus(CalendarDay day, int days) =>
    CalendarDay.of(day.toDateTime().add(Duration(days: days)));

CalendarDay _nextWeekday(
  CalendarDay today,
  int weekday, {
  required ClockTime now,
  ClockTime? time,
}) {
  var ahead = (weekday - today.toDateTime().weekday) % 7;
  if (ahead == 0 && time != null && !_after(time, now)) ahead = 7;
  return _plus(today, ahead);
}

/// [weekday] in the week after [today]'s, weeks running Monday to Sunday.
CalendarDay _inNextWeek(CalendarDay today, int weekday) {
  final monday = _plus(
    today,
    DateTime.daysPerWeek - today.toDateTime().weekday + 1,
  );
  return _plus(monday, weekday - DateTime.monday);
}

bool _after(ClockTime a, ClockTime b) =>
    a.hour > b.hour || (a.hour == b.hour && a.minute > b.minute);

/// The day [month]/[day] in [year], or else the next one from [today] on.
/// Null for a day the calendar doesn't have ("Feb 30").
CalendarDay? _nextDate(CalendarDay today, int month, int day, {int? year}) {
  CalendarDay? on(int y) {
    if (month < 1 || month > 12 || day < 1) return null;
    final check = DateTime.utc(y, month, day);
    if (check.month != month || check.day != day) return null;
    return CalendarDay(y, month, day);
  }

  if (year != null) return on(year);
  final thisYear = on(today.year);
  if (thisYear == null) return on(today.year + 1);
  return thisYear.isBefore(today) ? on(today.year + 1) : thisYear;
}
