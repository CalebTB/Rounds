import 'package:intl/intl.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../l10n/generated/app_localizations.dart';
import 'one_off.dart';

/// A one-off's day as its rows say it, "Sat, Dec 19", in the words of
/// [locale]: [startsOn], or [startsAt]'s day in [zone]. Null with no day.
String? oneOffDayWords({
  required DateTime? startsAt,
  required CalendarDay? startsOn,
  required PhoneTimeZone zone,
  required String locale,
}) {
  final day = startsOn ?? (startsAt == null ? null : zone.dayOf(startsAt));
  return day == null ? null : DateFormat.MMMEd(locale).format(day.toDateTime());
}

/// A one-off's line in the group selector's menu (V2SelectorOpen): "Over ·
/// Sat, Nov 14" once it is over at [now], "Sat, Dec 19 · You're hosting"
/// for its host, "Sat, Dec 5 · Maya invited you" for a guest when its
/// host's name is known, or its day alone; "Day not set yet" with no day.
String oneOffSelectorLine(
  OneOff oneOff, {
  required AppLocalizations strings,
  required PhoneTimeZone zone,
  required DateTime now,
  required String locale,
}) {
  final day = oneOffDayWords(
    startsAt: oneOff.startsAt,
    startsOn: oneOff.startsOn,
    zone: zone,
    locale: locale,
  );
  if (oneOff.isOverAt(now)) {
    return day == null
        ? strings.groupSelectorOneOffOverNoDay
        : strings.groupSelectorOneOffOver(day);
  }
  if (oneOff.isHost) {
    return day == null
        ? strings.groupSelectorOneOffHostingNoDay
        : strings.groupSelectorOneOffHosting(day);
  }
  final host = oneOff.hostName;
  if (host != null && host.isNotEmpty) {
    return day == null
        ? strings.groupSelectorOneOffInvitedNoDay(host)
        : strings.groupSelectorOneOffInvited(day, host);
  }
  return day ?? strings.groupSelectorOneOffNoDay;
}
