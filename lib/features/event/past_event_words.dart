import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/event.dart';

/// How a past event's page words what it keeps (MvpEventPast), from the
/// strings file in the phone's region.
extension PastEventWords on AppLocalizations {
  /// The line under the title: its day on this phone's calendar and its
  /// place, "Sat, Oct 17 · Sam's backyard", with the year for a day in an
  /// earlier year than [today]'s, and the day alone with no place. No
  /// time: the board has none.
  String pastEventLine(Event event, PhoneTimeZone zone, CalendarDay today) {
    final day = event.datedStart.dayIn(zone);
    final place = event.placeName;
    final reading = day.toDateTime();
    final thisYear = day.year == today.year;
    if (place == null) {
      return thisYear ? eventDay(reading) : pastEventDayOfYear(reading);
    }
    return thisYear
        ? pastEventDayAndPlace(reading, place)
        : pastEventDayAndPlaceOfYear(reading, place);
  }

  /// Who came, as the names line words it (MvpEventPast: "You, Sam,
  /// Jordan, Priya and 4 more"): the first four of [names], in the order
  /// their faces show, and everyone else counted, [guests] among them.
  /// When every friend who went is named and only guests are left, they
  /// are called guests ("You, Jordan, Casey and 1 guest"), so a guest
  /// never reads as a friend left out. Null when nobody went.
  String? pastEventCame(List<String> names, {int guests = 0}) {
    final named = names.take(4).toList();
    final more = names.length - named.length + guests;
    if (named.isEmpty) return null;
    if (names.length == named.length && guests > 0) {
      return switch (named) {
        [final a] => pastEventCameOneGuests(a, guests),
        [final a, final b] => pastEventCameTwoGuests(a, b, guests),
        [final a, final b, final c] => pastEventCameThreeGuests(
          a,
          b,
          c,
          guests,
        ),
        [final a, final b, final c, final d, ...] => pastEventCameFourGuests(
          a,
          b,
          c,
          d,
          guests,
        ),
        _ => null,
      };
    }
    if (more == 0) {
      return switch (named) {
        [final a] => pastEventCameOne(a),
        [final a, final b] => pastEventCameTwo(a, b),
        [final a, final b, final c] => pastEventCameThree(a, b, c),
        [final a, final b, final c, final d, ...] => pastEventCameFour(
          a,
          b,
          c,
          d,
        ),
        _ => null,
      };
    }
    return switch (named) {
      [final a] => pastEventCameOneMore(a, more),
      [final a, final b] => pastEventCameTwoMore(a, b, more),
      [final a, final b, final c] => pastEventCameThreeMore(a, b, c, more),
      [final a, final b, final c, final d, ...] => pastEventCameFourMore(
        a,
        b,
        c,
        d,
        more,
      ),
      _ => null,
    };
  }
}
