import 'package:intl/intl.dart';

import '../../../core/clock/calendar_day.dart';

/// The day a group keeps Rounds+ until, as "The Usuals keeps Rounds+ until
/// Jan 9" says it (V2PlusLeave). The board leaves the year out, and so does
/// this while the words can only mean the next such day. A yearly pass
/// bought today runs to this same day next year, which would read as today:
/// that one has its year.
String keepsPlusUntil(
  CalendarDay until, {
  required CalendarDay today,
  required String locale,
}) {
  final yearFromToday = DateTime.utc(today.year + 1, today.month, today.day);
  final aYearOrMore = !until.toDateTime().isBefore(yearFromToday);
  final format = aYearOrMore
      ? DateFormat.yMMMd(locale)
      : DateFormat.MMMd(locale);
  return format.format(until.toDateTime());
}
