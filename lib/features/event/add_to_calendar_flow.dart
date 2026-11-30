import 'package:material_ui/material_ui.dart';

import '../../core/calendar/calendar_adder.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/event.dart';
import 'event_calendar_entry.dart';

/// Add to calendar, from the event's More menu (MvpEventMenu; decision 10):
/// opens the phone's own add-event screen filled in with [event]
/// (`eventCalendarEntry`), where the person saves it or cancels. When it
/// can't open, as with calendar access turned off, a problem toast says
/// so, with Retry.
Future<void> addEventToCalendar(
  BuildContext context, {
  required CalendarAdder calendar,
  required Event event,
  required PhoneTimeZone zone,
}) async {
  final strings = AppLocalizations.of(context);
  final toasts = ToastHost.maybeOf(context);
  final entry = eventCalendarEntry(event, zone: zone, strings: strings);
  Future<void> add() async {
    if (await calendar.add(entry)) return;
    toasts?.show(
      AppToastMessage.problem(strings.eventCalendarFailed, onRetry: add),
    );
  }

  await add();
}
