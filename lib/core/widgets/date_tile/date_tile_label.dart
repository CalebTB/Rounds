import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../clock/calendar_day.dart';
import '../../theme/theme.dart';

/// The word over a date tile's day (DateTile README, Rules): the weekday
/// ("THU") when [day] is within the next seven days of [today], the month
/// ("NOV") otherwise. Uppercase, three letters, in the English words of
/// [locale], the phone's region ("en_GB"), as every date is (decision 22).
///
/// "Within the next seven days" is today and the seven days after it, as
/// the boards draw it: with today Thursday, Nov 26 (MvpHome's "in 19 days"
/// to Dec 15), Dec 3 reads "THU" and Dec 4 "DEC" (MvpPollGrid). A day
/// before today, a past event, reads its month.
String dateTileLabel({
  required CalendarDay day,
  required CalendarDay today,
  required String locale,
}) {
  final ahead = today.daysUntil(day);
  final soon = ahead >= 0 && ahead <= DateTime.daysPerWeek;
  final format = soon ? DateFormat.E(locale) : DateFormat.MMM(locale);
  final word = format.format(day.toDateTime());
  return word.characters
      .take(ComponentAmounts.dateTileLabelLetters)
      .toString()
      .toUpperCase();
}
