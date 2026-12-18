import '../../../core/clock/calendar_day.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The card's day, "Tuesday, Dec 15", over the envelope's greeting and the
/// card's (V2BdayEnvelope, V2BdayCardOpen). Never the year.
String birthdayCardDay(AppLocalizations strings, CalendarDay day) {
  final date = day.toDateTime();
  return strings.birthdayCardDay(date, date);
}

/// "Happy birthday, Priya", or "Happy birthday" when the birthday person's
/// name couldn't be read.
String birthdayGreeting(AppLocalizations strings, String? name) => name == null
    ? strings.birthdayGreetingNoName
    : strings.birthdayGreeting(name);

/// "Seven friends signed it for you.": the count in a word up to ten, as
/// the board writes it, then in figures.
String birthdaySigners(AppLocalizations strings, int count) =>
    strings.birthdayCardSigners(birthdaySignerWord(count), count);

/// [count] as `birthdayCardSigners`' select key: one to ten as a word,
/// else other.
String birthdaySignerWord(int count) => switch (count) {
  1 => 'one',
  2 => 'two',
  3 => 'three',
  4 => 'four',
  5 => 'five',
  6 => 'six',
  7 => 'seven',
  8 => 'eight',
  9 => 'nine',
  10 => 'ten',
  _ => 'other',
};
