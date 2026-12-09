import 'package:intl/intl.dart';

import '../../../core/clock/calendar_day.dart';
import '../../../core/clock/phone_time_zone.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../group_summary.dart';

/// A menu row's second line (V2SelectorOpen): "Next: Friendsgiving · Sat"
/// with the weekday while the event is within the next seven days of
/// [today], "Dec 12" after that, in the words of [locale]. "Next:
/// Friendsgiving" while it has no day yet, "Nothing planned" with no next
/// event.
String groupNextLine(
  GroupSummary group, {
  required AppLocalizations strings,
  required PhoneTimeZone zone,
  required CalendarDay today,
  required String locale,
}) {
  final title = group.nextEventTitle;
  if (title == null) return strings.groupSelectorNothingPlanned;
  final at = group.nextEventStartsAt;
  final day = group.nextEventStartsOn ?? (at == null ? null : zone.dayOf(at));
  if (day == null) return strings.groupSelectorNextNoDay(title);
  final ahead = today.daysUntil(day);
  final soon = ahead >= 0 && ahead < DateTime.daysPerWeek;
  final format = soon ? DateFormat.E(locale) : DateFormat.MMMd(locale);
  return strings.groupSelectorNext(title, format.format(day.toDateTime()));
}
