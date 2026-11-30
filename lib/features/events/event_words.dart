import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../event/event_when_words.dart';
import 'event.dart';
import 'event_start.dart';

/// The [parts] that aren't empty, in order, joined with middle dots
/// ("5 PM · Jordan's place · 8 going"), or null when all of them are.
String? eventDetailsLine(AppLocalizations strings, List<String?> parts) {
  final shown = [
    for (final part in parts)
      if (part != null && part.trim().isNotEmpty) part,
  ];
  return switch (shown) {
    [] => null,
    [final only] => only,
    [final first, final second] => strings.eventDetailsTwo(first, second),
    [final first, final second, final third, ...] => strings.eventDetailsThree(
      first,
      second,
      third,
    ),
  };
}

/// [event]'s time and place as a card's details line words them, each left
/// out when it has none: an all-day event has no time. The time is on the
/// phone's own clock, as the phone is set to 12- or 24-hour time
/// ([twentyFourHour], `MediaQuery.alwaysUse24HourFormatOf`), as the event
/// page words it (`EventWhenWords.eventClockTime`). The headcount, when a
/// card shows one, comes last: [going], left out while nobody is.
String? eventCardDetails(
  AppLocalizations strings,
  Event event, {
  required PhoneTimeZone zone,
  required bool twentyFourHour,
  int going = 0,
}) {
  final start = event.start;
  return eventDetailsLine(strings, [
    if (start is StartsAt)
      strings.eventClockTime(
        zone.wallClock(start.moment),
        twentyFourHour: twentyFourHour,
      ),
    event.placeName,
    if (going > 0) strings.eventGoingCount(going),
  ]);
}

/// The whole of [day], for a screen reader, which skips the date tile:
/// "Saturday, November 28" (DateTile README, "the full date is read from
/// the card's text").
String eventCardDaySpoken(AppLocalizations strings, CalendarDay day) =>
    strings.eventCardDay(day.toDateTime());

/// Who cancelled [event], as its card says under the struck-through title
/// (MvpEvents): "Cancelled by Sam", "Cancelled by you" for [personId] as
/// its host, or "Cancelled" once the host has left [crew].
String eventCancelledLine(
  AppLocalizations strings,
  Event event, {
  required CrewGroup crew,
  required String? personId,
}) {
  if (event.isHostedBy(personId)) return strings.eventCardCancelledByYou;
  final host = crew.member(event.creatorId);
  return host == null
      ? strings.eventCardCancelledNoHost
      : strings.eventCardCancelledBy(host.firstName);
}
