import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../event/event_when_words.dart';
import '../events/event_start.dart';
import 'poll_option.dart';
import 'poll_view.dart';

/// How a date poll's page words its parts, from the strings file.
extension PollWords on AppLocalizations {
  /// The day line until the host picks (Sprint 7, decision 3): "Day not
  /// set yet · 7 PM", the time read on this phone from the first day
  /// offered, or "Day not set yet" for a poll with no time.
  String pollWhen(
    List<PollOption> options,
    PhoneTimeZone zone, {
    required bool twentyFourHour,
  }) {
    final first = options.isEmpty ? null : options.first.start;
    return switch (first) {
      StartsAt(:final moment) => pollDayNotSetAt(
        eventClockTime(zone.wallClock(moment), twentyFourHour: twentyFourHour),
      ),
      StartsOn() || null => pollDayNotSet,
    };
  }

  /// A day's full name and date, "Saturday, Dec 5", for a screen reader.
  String pollDayName(CalendarDay day) =>
      pollDayLabel(day.toDateTime(), day.toDateTime());

  /// A day's count line: "4 of 8 can", or, on the host's leading days,
  /// "6 of 8 can · most so far" (MvpPollHost).
  String pollCountLine(PollDayView day, int total, {required bool most}) => most
      ? pollCanCountMost(day.canCount, total)
      : pollCanCount(day.canCount, total);

  /// The line under a friend's vote rows (MvpPoll): how to answer before
  /// any answer, how many days are left, then who picks once all are.
  String pollVoteStatus(PollView view) {
    final left = view.leftToAnswer;
    final host = view.host;
    if (left == view.days.length) return pollVoteStart;
    if (left > 0) return pollVoteLeft(left);
    return host == null
        ? pollVoteAllAnsweredNoHost
        : pollVoteAllAnswered(host.firstName);
  }

  /// The confirm sheet's line (MvpPollPick): who is marked Going, who is
  /// asked to reply, by name for one or two and "the rest" past that
  /// (MotionPoll's sheet), then that everyone is told.
  String pollPickLine({
    required int goingCount,
    required List<CrewMember> leftToReply,
  }) {
    final going = pollPickGoing(goingCount);
    return switch (leftToReply) {
      [] => pollPickBodyAll(going),
      [final one] => pollPickBody(going, pollPickRestOne(one.firstName)),
      [final first, final second] => pollPickBody(
        going,
        pollPickRestTwo(first.firstName, second.firstName),
      ),
      _ => pollPickBody(going, pollPickRestMany),
    };
  }
}
