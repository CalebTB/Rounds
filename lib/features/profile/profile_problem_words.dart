import '../../l10n/generated/app_localizations.dart';
import 'profile_checks.dart';

/// What the first name's error line says, or null with no problem.
/// [max] is the limit the too-long line names.
String? nameProblemWords(
  AppLocalizations strings,
  NameProblem? problem, {
  required int? max,
}) => switch (problem) {
  null => null,
  NameProblem.missing => strings.profileFirstNameMissing,
  NameProblem.tooLong when max != null => strings.profileFirstNameTooLong(max),
  NameProblem.tooLong || NameProblem.refused => strings.profileFirstNameRefused,
};

/// What the birthday's one line says, or null with no problem, given the
/// [month] picked, its name in the phone's language, and the [year] typed
/// if it is a plausible one. [latestYear] is the latest birth year.
String? birthdayProblemWords(
  AppLocalizations strings,
  BirthdayProblem? problem, {
  required int? month,
  required String? monthName,
  required int? year,
  required int latestYear,
}) {
  final lastDay = BirthdayRules.lastDay(month);
  return switch (problem) {
    null => null,
    BirthdayProblem.monthMissing => strings.profileMonthMissing,
    BirthdayProblem.dayMissing => strings.profileDayMissing,
    BirthdayProblem.dayNotInMonth when monthName != null =>
      strings.profileDayNotInMonth(monthName, lastDay),
    BirthdayProblem.dayNotValid ||
    BirthdayProblem.dayNotInMonth => strings.profileDayNotValid(lastDay),
    BirthdayProblem.dayNotInYear when year != null =>
      strings.profileDayNotInYear(year),
    BirthdayProblem.dayNotInYear || BirthdayProblem.yearNotPlausible =>
      strings.profileYearNotPlausible(BirthdayRules.earliestYear, latestYear),
  };
}
