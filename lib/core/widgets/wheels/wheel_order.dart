import 'package:intl/intl.dart';

import 'picked_date.dart';

/// A column of the time wheel. [period] is AM or PM.
enum TimePart { hour, minute, period }

/// The date wheel's columns in the order the phone's region writes a date
/// (Sprint 1, decisions 22 and 31): month, day, year on a US phone ("MMMM
/// d, y"), day, month, year on a UK one ("d MMMM y"). It comes from intl's
/// pattern for [locale], so every region follows its own, with no list of
/// countries here.
List<DatePart> dateWheelOrder(String locale) {
  final pattern = _unquoted(DateFormat.yMMMMd(locale).pattern!);
  final at = {
    DatePart.month: _firstOf(pattern, 'ML'),
    DatePart.day: _firstOf(pattern, 'd'),
    DatePart.year: _firstOf(pattern, 'y'),
  };
  return DatePart.values.toList()..sort((a, b) => at[a]!.compareTo(at[b]!));
}

/// The time wheel's columns. Hours 0 to 23 and the minute on a phone set
/// to 24-hour time; otherwise the hour, the minute and AM or PM, which
/// goes first only where intl's pattern for [locale] puts it first.
List<TimePart> timeWheelOrder(String locale, {required bool twentyFourHour}) {
  if (twentyFourHour) return const [TimePart.hour, TimePart.minute];
  final pattern = _unquoted(DateFormat.jm(locale).pattern!);
  final period = pattern.indexOf('a');
  final periodFirst = period >= 0 && period < _firstOf(pattern, 'hHkK');
  return periodFirst
      ? const [TimePart.period, TimePart.hour, TimePart.minute]
      : const [TimePart.hour, TimePart.minute, TimePart.period];
}

/// [pattern] without its quoted words, whose letters aren't fields.
String _unquoted(String pattern) => pattern.replaceAll(RegExp("'[^']*'"), '');

/// Where the first of [letters] is in [pattern], or its end when none is.
int _firstOf(String pattern, String letters) {
  for (var i = 0; i < pattern.length; i++) {
    if (letters.contains(pattern[i])) return i;
  }
  return pattern.length;
}
