import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../l10n/generated/app_localizations.dart';
import 'split_offer.dart';

/// How Home's split offer card words when the event was, on this phone's
/// calendar.
extension SplitOfferWords on AppLocalizations {
  /// The card's eyebrow, "Friendsgiving · last night" (V2CostOffer): the
  /// event's day is the one before its end, which is the first moment of
  /// the next, as this phone counts days.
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
    final end = zone.dayOf(offer.endsAt);
    final day = CalendarDay.of(DateTime.utc(end.year, end.month, end.day - 1));
    final days = day.daysUntil(today);
    final when = days <= 0
        ? splitOfferToday
        : days == 1
        ? splitOfferLastNight
        : splitOfferWeekday(day.toDateTime());
    return splitOfferWhen(offer.title, when);
  }
}
