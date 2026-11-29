import 'package:intl/intl.dart';

import 'date_wheel_choices.dart';
import 'wheel_column.dart';

/// The date wheel's words in one language: each month's, day's and year's
/// row, and the words each column holds its width with. Each is written
/// once, and each column's rows are built once for each run of values, so
/// turning the wheel hands its columns the same rows again rather than
/// writing them all anew (`WheelColumn`).
class DateWheelWords {
  DateWheelWords({
    required String locale,
    required List<String> monthNames,
    required String noYear,
    required List<int?> years,
  }) : monthHolds = monthNames,
       dayHolds = _daysIn(locale),
       yearRows = _yearRows(locale, years, noYear: noYear) {
    yearHolds = [
      for (final row in yearRows)
        if (row.shown.isNotEmpty) row.shown,
    ];
  }

  /// Every month's name, January first.
  final List<String> monthHolds;

  /// Every day's word, the 1st to the 31st.
  final List<String> dayHolds;

  /// The Year column, top to bottom, with a blank "No year" row first
  /// when the year is optional.
  final List<WheelRow> yearRows;

  /// Every year's word.
  late final List<String> yearHolds;

  final _monthRows = <(int, int), List<WheelRow>>{};
  final _dayRows = <(int, int), List<WheelRow>>{};

  /// The Month column's rows for [months], a run of months in order such
  /// as `DateWheelChoices.monthsIn` gives.
  List<WheelRow> monthRows(List<int> months) =>
      _monthRows[(months.first, months.last)] ??= [
        for (final month in months) WheelRow(monthHolds[month - 1]),
      ];

  /// The Day column's rows for [days], a run of days in order such as
  /// `DateWheelChoices.daysIn` gives.
  List<WheelRow> dayRows(List<int> days) =>
      _dayRows[(days.first, days.last)] ??= [
        for (final day in days) WheelRow(dayHolds[day - 1]),
      ];

  static List<String> _daysIn(String locale) {
    final format = DateFormat.d(locale);
    return [
      for (var day = 1; day <= DateWheelChoices.mostDays; day++)
        format.format(DateTime(2000, 1, day)),
    ];
  }

  static List<WheelRow> _yearRows(
    String locale,
    List<int?> years, {
    required String noYear,
  }) {
    final format = DateFormat.y(locale);
    return [
      for (final year in years)
        year == null
            ? WheelRow('', said: noYear)
            : WheelRow(format.format(DateTime(year))),
    ];
  }
}
