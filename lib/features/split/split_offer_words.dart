import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_time.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../l10n/generated/app_localizations.dart';
import 'split_offer.dart';

/// How Home's split offer card words when the event was, on this phone's
/// calendar.
extension SplitOfferWords on AppLocalizations {
  /// The card's eyebrow, "Friendsgiving · last night" (V2CostOffer), for
  /// the event's own day ([splitOfferDay]).
  /// The day before [today] is "last night", as the board words it; two
  /// days or more ago it is the weekday, as Notifications words its days
  /// ("Saturday"), since an offer lasts only 3 days; and an event whose
  /// day hasn't ended here yet, in a zone ahead of the phone's, is
  /// "today".
  String splitOfferEyebrow(
    SplitOffer offer, {
    required CalendarDay today,
    required PhoneTimeZone zone,
  }) {
    final day = splitOfferDay(offer.endsAt, zone);
    final days = day.daysUntil(today);
    final when = days <= 0
        ? splitOfferToday
        : days == 1
        ? splitOfferLastNight
        : splitOfferWeekday(day.toDateTime());
    return splitOfferWhen(offer.title, when);
  }
}

/// The day an offer's event was on, where it was: the day before its end,
/// which is the midnight starting the next day in the event's own zone.
///
/// When that end is midnight on this phone too (the event is in the
/// phone's zone, the usual case), the phone's calendar says it. Otherwise
/// the end is read in UTC and taken to the nearest midnight, which is the
/// event's own for every zone from 11 hours behind UTC to 12 ahead: so an
/// event on Sunday in New York reads Sunday on a phone in Chicago, not
/// Saturday.
CalendarDay splitOfferDay(DateTime endsAt, PhoneTimeZone zone) {
  if (zone.timeOf(endsAt) == ClockTime.midnight) {
    final end = zone.dayOf(endsAt);
    return CalendarDay.of(DateTime.utc(end.year, end.month, end.day - 1));
  }
  final utc = endsAt.toUtc();
  final pastNoon = utc.hour >= Duration.hoursPerDay ~/ 2 ? 1 : 0;
  return CalendarDay.of(
    DateTime.utc(utc.year, utc.month, utc.day + pastNoon - 1),
  );
}
