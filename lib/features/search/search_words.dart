import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/clock/phone_today.dart';
import '../../l10n/generated/app_localizations.dart';
import '../event/event_when_words.dart';
import '../events/event_start.dart';
import '../events/event_words.dart';
import 'search_results.dart';

/// How the search page words its rows, from the strings file in the
/// phone's region.
extension SearchWords on AppLocalizations {
  /// A day in a found row: "Fri, Jan 1", with its year when it is in an
  /// earlier year, so an old event can't be taken for a coming one.
  String searchDayOf(CalendarDay day, PhoneToday today) =>
      day.year < today.day.year
      ? searchEventDayOfYear(day.toDateTime())
      : searchEventDay(day.toDateTime());

  /// The line under a found event's name: "Fri, Jan 1 · Pine Lake". A
  /// date poll with no day yet says so in the day's place.
  String? searchEventLine(
    FoundEvent event,
    PhoneTimeZone zone,
    PhoneToday today,
  ) {
    final start = event.start;
    return eventDetailsLine(this, [
      start == null ? pollPickingChip : searchDayOf(start.dayIn(zone), today),
      event.placeName,
    ]);
  }

  /// When a found message was written, as the row's end says it: the time
  /// today ("12:22 PM"), the weekday in the last week ("Tuesday"), else
  /// the day ("Jul 19"), with its year when it is in an earlier year.
  String searchMessageWhen(
    DateTime writtenAt,
    PhoneTimeZone zone,
    PhoneToday today, {
    required bool twentyFourHour,
  }) {
    final day = zone.dayOf(writtenAt);
    final daysAgo = day.daysUntil(today.day);
    if (daysAgo <= 0) {
      final reading = zone.wallClock(writtenAt);
      return twentyFourHour
          ? eventTime24Hour(reading)
          : eventTimeWithMinutes(reading);
    }
    if (daysAgo < DateTime.daysPerWeek) {
      return searchMessageWeekday(day.toDateTime());
    }
    return day.year < today.day.year
        ? searchMessageDayOfYear(day.toDateTime())
        : searchMessageDay(day.toDateTime());
  }

  /// The line under the latest event on a place's sheet: "Fri, Jan 1 ·
  /// 9 AM · 1 more event here", the time left out for a day with none and
  /// the count when it is the only event there.
  String? searchPlaceLatestLine(
    EventStart? start,
    PhoneTimeZone zone,
    PhoneToday today, {
    required int eventCount,
    required bool twentyFourHour,
  }) => eventDetailsLine(this, [
    if (start != null) searchDayOf(start.dayIn(zone), today),
    if (start is StartsAt)
      eventClockTime(
        zone.wallClock(start.moment),
        twentyFourHour: twentyFourHour,
      ),
    if (eventCount > 1) searchPlaceMore(eventCount - 1),
  ]);
}
