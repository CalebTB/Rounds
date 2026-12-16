import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_time.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/events_failure.dart';

/// The day row's value: "Sat, Nov 28" in the order of the phone's region,
/// with the year when it isn't [thisYear], so next year's Nov 28 doesn't
/// read as this year's.
String eventDayWords(
  AppLocalizations strings,
  CalendarDay day, {
  required int thisYear,
}) {
  // Midnight UTC on the day: intl reads its fields, the weekday and the
  // month, and nothing is turned into local time.
  final fields = day.toDateTime();
  return day.year == thisYear
      ? strings.eventFormDay(fields)
      : strings.eventFormDayOtherYear(fields);
}

/// The time row's value, the start only (decision 1): "5:00 PM", or
/// "17:00" on a phone set to 24-hour time, as the time picker shows it.
String eventTimeWords(
  AppLocalizations strings,
  ClockTime time, {
  required bool twentyFourHour,
}) {
  // Any day will do: only the hour and minute are written.
  final fields = DateTime.utc(2000, 1, 1, time.hour, time.minute);
  return twentyFourHour
      ? strings.eventFormTime24Hour(fields)
      : strings.eventFormTime(fields);
}

/// What the problem toast says when Send ([isNew]) or Save changes didn't
/// work. A refused text says so, as do an event cancelled meanwhile and
/// Secret Santa turned off after the draw; anything else couldn't get
/// through.
String eventSaveProblemWords(
  AppLocalizations strings,
  EventsProblem problem, {
  required bool isNew,
}) => switch (problem) {
  EventsProblem.refused => strings.eventFormTextRefused,
  EventsProblem.cancelled => strings.eventFormCancelledRefused,
  EventsProblem.alreadyDrawn => strings.eventFormDrawnRefused,
  // A poll has no Edit (Sprint 7, decision 3), so the poll problems can't
  // reach this form; if one did, it couldn't get through.
  EventsProblem.notFound ||
  EventsProblem.notAMember ||
  EventsProblem.idTaken ||
  EventsProblem.polling ||
  EventsProblem.pollClosed ||
  EventsProblem.dayPassed ||
  EventsProblem.alreadyAnEvent ||
  EventsProblem.headcountClosed ||
  EventsProblem.nobodyIn ||
  EventsProblem.unreachable =>
    isNew ? strings.eventFormSendFailed : strings.eventFormSaveFailed,
};
