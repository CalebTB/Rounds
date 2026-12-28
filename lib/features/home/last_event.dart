import '../../core/clock/calendar_day.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/event_summary.dart';

/// How long the group's last event stays on Home, from the end of its day
/// (V2HomeCover, "Home, the week after an event").
const lastEventShows = Duration(days: 7);

/// The group's last event while it is still on Home at [now]: the newest
/// of [past] (`pastEventsProvider`) that wasn't cancelled, for a week after
/// it, or null.
EventSummary? lastEventOf(List<EventSummary> past, DateTime now) {
  for (final summary in past) {
    if (summary.event.isCancelled) continue;
    final ended = summary.event.endsAt;
    return ended != null && ended.add(lastEventShows).isAfter(now)
        ? summary
        : null;
  }
  return null;
}

/// The heading over the last event, which was on [day]: "Last
/// weekend" for one on Friday to Sunday, "This weekend" while that weekend
/// is still going, and "This past week" for a weekday.
String lastEventHeading(
  AppLocalizations strings, {
  required CalendarDay day,
  required CalendarDay today,
}) {
  final weekday = day.toDateTime().weekday;
  if (weekday < DateTime.friday) return strings.eventCoverPastWeek;
  final since = today.toDateTime().difference(day.toDateTime()).inDays;
  return weekday + since <= DateTime.sunday
      ? strings.eventCoverThisWeekend
      : strings.eventCoverLastWeekend;
}
