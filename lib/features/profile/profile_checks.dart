/// What Your profile checks before it saves: the first name, and the
/// birthday the way the server's checks on `profiles` take it.
library;

/// What can be wrong with the first name.
enum NameProblem {
  /// Nothing but spaces.
  missing,

  /// Longer than `app_config`'s limit, counted in code points.
  tooLong,

  /// The server refused it: nothing visible, or a text-direction control.
  refused,
}

/// What can be wrong with the birthday. Each one marks the fields it is
/// about, and the birthday shows one line for all three fields.
enum BirthdayProblem {
  monthMissing,
  dayMissing,

  /// A day no month has: 0, 00, or more than 31.
  dayNotValid,

  /// A day past the month's end, such as April 31.
  dayNotInMonth,

  /// February 29 in a year that isn't a leap year.
  dayNotInYear,

  /// A year that can't be a birth year.
  yearNotPlausible;

  bool get marksMonth => this == monthMissing;

  bool get marksDay => switch (this) {
    dayMissing || dayNotValid || dayNotInMonth || dayNotInYear => true,
    _ => false,
  };

  bool get marksYear => this == yearNotPlausible || this == dayNotInYear;
}

/// The calendar facts the server checks against (the `profiles_birth_*`
/// constraints).
abstract final class BirthdayRules {
  /// The earliest birth year the server takes.
  static const int earliestYear = 1900;

  /// How many digits the day and the year fields take.
  static const int dayDigits = 2;
  static const int yearDigits = 4;

  static const int _longestMonth = 31;
  static const int _february = 2;
  static const int _leapDay = 29;
  static const Set<int> _thirtyDayMonths = {4, 6, 9, 11};

  /// The last day [month] can have: 29 for February, since a birthday on
  /// the 29th is real. With no month yet, the longest month's.
  static int lastDay(int? month) {
    if (month == _february) return _leapDay;
    if (_thirtyDayMonths.contains(month)) return _longestMonth - 1;
    return _longestMonth;
  }

  static bool isLeapYear(int year) =>
      year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);

  static bool isLeapDay(int month, int day) =>
      month == _february && day == _leapDay;
}

/// The trimmed first name's problem, or null when it can be saved. [max]
/// is the limit from `app_config`, or null while it isn't known.
NameProblem? checkFirstName(String typed, {int? max}) {
  final name = typed.trim();
  if (name.isEmpty) return NameProblem.missing;
  if (max != null && name.runes.length > max) return NameProblem.tooLong;
  return null;
}

/// The month's problem: it is required.
BirthdayProblem? checkMonth(int? month) =>
    month == null ? BirthdayProblem.monthMissing : null;

/// The typed day's problem, against the [month] when one is picked and
/// the [year] when a plausible one is typed.
BirthdayProblem? checkDay(String typed, {int? month, int? year}) {
  if (typed.isEmpty) return BirthdayProblem.dayMissing;
  final day = int.tryParse(typed);
  if (day == null || day < 1 || day > BirthdayRules.lastDay(null)) {
    return BirthdayProblem.dayNotValid;
  }
  if (month == null) return null;
  if (day > BirthdayRules.lastDay(month)) return BirthdayProblem.dayNotInMonth;
  if (year != null &&
      BirthdayRules.isLeapDay(month, day) &&
      !BirthdayRules.isLeapYear(year)) {
    return BirthdayProblem.dayNotInYear;
  }
  return null;
}

/// The typed year's problem. It is optional, so an empty year is fine;
/// otherwise it runs from [BirthdayRules.earliestYear] to [latest].
BirthdayProblem? checkYear(String typed, {required int latest}) {
  if (typed.isEmpty) return null;
  final year = int.tryParse(typed);
  if (year == null || year < BirthdayRules.earliestYear || year > latest) {
    return BirthdayProblem.yearNotPlausible;
  }
  return null;
}

/// The typed year as a number, when it is one [checkYear] takes.
int? plausibleYear(String typed, {required int latest}) =>
    checkYear(typed, latest: latest) == null ? int.tryParse(typed) : null;
