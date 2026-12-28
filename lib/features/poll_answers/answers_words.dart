import '../../core/clock/phone_time_zone.dart';
import '../../l10n/generated/app_localizations.dart';
import '../event/event_when_words.dart';
import '../events/event_start.dart';
import '../poll/poll_option.dart';
import 'answers_table.dart';

/// How Everyone's answers words its lines (MvpPollGrid), from the strings
/// file in the phone's region. Every day reads on this phone: a poll with
/// a time in the phone's own zone, one without the same date everywhere
/// (Sprint 7, decision 4).
extension AnswersWords on AppLocalizations {
  /// The line under the title: "7 of 8 have answered. Saturday is ahead."
  /// Out of the group's active members, everyone down the side. A tie of
  /// two names both days, a bigger one counts them, and with nobody able
  /// to make any day it says so.
  String pollAnswersSummary(AnswersTable table, {required PhoneTimeZone zone}) {
    final best = table.bestDays;
    String name(PollOption day) => pollAnswersDayName(day, table.days, zone);
    final standing = switch (best) {
      [] => pollAnswersNobodyCan,
      [final day] => pollAnswersAhead(name(day)),
      [final first, final second] => pollAnswersTiedTwo(
        name(first),
        name(second),
      ),
      _ => pollAnswersTiedMany(best.length),
    };
    return pollAnswersLine(
      pollAnswersAnswered(table.answered, table.people.length),
      standing,
    );
  }

  /// [day] by its weekday on this phone ("Saturday"), or, when another of
  /// [days] falls on the same weekday, by its date ("Sat, Dec 5"), so the
  /// words name one day.
  String pollAnswersDayName(
    PollOption day,
    List<PollOption> days,
    PhoneTimeZone zone,
  ) {
    final date = day.start.dayIn(zone).toDateTime();
    final shared = days.any(
      (other) =>
          other.id != day.id &&
          other.start.dayIn(zone).toDateTime().weekday == date.weekday,
    );
    return shared ? pollAnswersDate(date) : pollAnswersWeekday(date);
  }

  /// "All 7 PM": the time of the first day offered on this phone's clock
  /// (Sprint 7, decision 3), or null for a poll with no time.
  String? pollAnswersTimeLine(
    AnswersTable table,
    PhoneTimeZone zone, {
    required bool twentyFourHour,
  }) => switch (pollAnswersTimeAlone(
    table,
    zone,
    twentyFourHour: twentyFourHour,
  )) {
    null => null,
    final time => pollAnswersAllAt(time),
  };

  /// "7 PM": that time alone, for where the names have little room
  /// (V2DaysTenGridLarge), or null for a poll with no time.
  String? pollAnswersTimeAlone(
    AnswersTable table,
    PhoneTimeZone zone, {
    required bool twentyFourHour,
  }) {
    if (table.days.isEmpty) return null;
    return switch (table.days.first.start) {
      StartsAt(:final moment) => eventClockTime(
        zone.wallClock(moment),
        twentyFourHour: twentyFourHour,
      ),
      StartsOn() => null,
    };
  }
}
