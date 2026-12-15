import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/money_words.dart';
import 'waiting_ask.dart';
import 'waiting_person.dart';

/// How Who hasn't words its lists (V2NudgeWho), from the strings file.
extension WaitingWords on AppLocalizations {
  /// A list's heading, with how many are on it: "No answer yet · 1".
  String waitingSection(WaitingAsk ask, int count) => switch (ask) {
    WaitingAsk.answer => waitingAnswerSection(count),
    WaitingAsk.pay => waitingPaySection(count),
    WaitingAsk.bring => waitingBringSection(count),
  };

  /// The line under someone's name on [ask]'s list: "Asked 5 days ago",
  /// counted on this phone's calendar up to [today]; what they owe,
  /// "$16.00"; or "Nothing claimed".
  String waitingLine(
    WaitingAsk ask,
    WaitingPerson person, {
    required CalendarDay today,
    required PhoneTimeZone zone,
  }) => switch (ask) {
    WaitingAsk.answer => waitingAsked(_daysSince(person.askedAt, today, zone)),
    WaitingAsk.pay => amountWithCents(person.amountCents ?? 0),
    WaitingAsk.bring => waitingNothingClaimed,
  };

  static int _daysSince(
    DateTime? asked,
    CalendarDay today,
    PhoneTimeZone zone,
  ) {
    if (asked == null) return 0;
    final days = zone.dayOf(asked).daysUntil(today);
    return days < 0 ? 0 : days;
  }
}
