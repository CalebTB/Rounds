import 'picked_date.dart';

/// What the date wheel offers in each column, and the nearest day on offer
/// to any other (Sprint 1, decision 31). The Day column holds only the
/// days the month has.
class DateWheelChoices {
  /// A birthday: the year is optional, so the Year column starts with a
  /// blank "No year" row, then runs from [firstYear] to [lastYear]. With
  /// no year, or in a leap year, February has its 29th.
  const DateWheelChoices.birthday({
    required int firstYear,
    required int lastYear,
  }) : _firstYear = firstYear,
       _lastYear = lastYear,
       _from = null;

  /// An event's day: the year is required, and nothing before [today] is
  /// offered. The years run from this one to [yearsAhead] after it.
  DateWheelChoices.event({required DateTime today, required int yearsAhead})
    : _from = PickedDate.of(today),
      _firstYear = today.year,
      _lastYear = today.year + yearsAhead;

  final int _firstYear;
  final int _lastYear;

  /// The first day on offer, or null when every day of every month is.
  final PickedDate? _from;

  /// Whether the year can be left off.
  bool get yearOptional => _from == null;

  /// The Year column, top to bottom; null is the "No year" row.
  List<int?> get years => [
    if (yearOptional) null,
    for (var year = _firstYear; year <= _lastYear; year++) year,
  ];

  /// The Month column in [year].
  List<int> monthsIn(int? year) {
    final from = _from;
    final first = from != null && year == from.year ? from.month : 1;
    return [
      for (var month = first; month <= DateTime.monthsPerYear; month++) month,
    ];
  }

  /// The Day column in [month] of [year].
  List<int> daysIn(int month, int? year) {
    final from = _from;
    final first = from != null && year == from.year && month == from.month
        ? from.day
        : 1;
    return [for (var day = first; day <= lastDay(month, year); day++) day];
  }

  /// The last day [month] has in [year]. With no year February has its
  /// 29th, since a birthday on the 29th is real.
  static int lastDay(int month, int? year) =>
      DateTime.utc(year ?? _aLeapYear, month + 1, 0).day;

  static const int _aLeapYear = 2000;

  /// The most days a month has.
  static const int mostDays = 31;

  /// [date] when it is on offer, or else the nearest day that is: a year
  /// out of range moves to the nearest end, a day past the month's end to
  /// its last day, and a day before the first on offer to the first.
  PickedDate settle(PickedDate date) {
    var year = date.year;
    if (year == null) {
      if (!yearOptional) year = _firstYear;
    } else {
      year = year.clamp(_firstYear, _lastYear);
    }
    final month = date.month.clamp(1, DateTime.monthsPerYear);
    final day = date.day.clamp(1, lastDay(month, year));
    final from = _from;
    if (from != null && _before(month, day, year!, from)) return from;
    return PickedDate(month: month, day: day, year: year);
  }

  static bool _before(int month, int day, int year, PickedDate from) {
    if (year != from.year) return year < from.year!;
    if (month != from.month) return month < from.month;
    return day < from.day;
  }
}
