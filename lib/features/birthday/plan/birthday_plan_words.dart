import '../../../core/clock/calendar_day.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../birthday_models.dart';

/// How friends' birthday screens word a plan's day (bday-1, Part B), on
/// this phone's calendar.
extension BirthdayPlanWords on AppLocalizations {
  /// How long until a birthday [daysAway] days off: "today", "tomorrow",
  /// "in 2 weeks" when it is a whole number of weeks (V2BdayPlan,
  /// V2BdayHome), else "in 9 days".
  String birthdayWhen(int daysAway) {
    if (daysAway >= DateTime.daysPerWeek &&
        daysAway % DateTime.daysPerWeek == 0) {
      return birthdayPlanWeeks(daysAway ~/ DateTime.daysPerWeek);
    }
    return birthdayPlanCountdown(daysAway);
  }

  /// The plan page's line: "Tuesday, Dec 15 · in 2 weeks", and after the
  /// day "Tuesday, Dec 15 · 2 days ago" (V2BdayPlan, V2BdayPlanAfter).
  String birthdayPlanLine(BirthdayPlan plan, CalendarDay today) {
    final daysAway = today.daysUntil(plan.birthday);
    final day = plan.birthday.toDateTime();
    return birthdayPlanDayLine(
      day,
      day,
      daysAway >= 0 ? birthdayWhen(daysAway) : birthdayPlanAgo(-daysAway),
    );
  }
}

/// The plan's last open day, on the birthday's own calendar: the day its
/// close falls on, counted from the card's send ("until Dec 22",
/// V2BdayPlanAfter). Counted in whole days, so a clock change between
/// them doesn't move it.
CalendarDay birthdayPlanLastDay(BirthdayPlan plan) {
  final days =
      (plan.closesAt.difference(plan.sendsAt).inHours / Duration.hoursPerDay)
          .round();
  final close = plan.birthday.toDateTime().add(Duration(days: days));
  return CalendarDay(close.year, close.month, close.day);
}
