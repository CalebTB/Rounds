import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'calendar_adder.dart';
import 'calendar_subscriber.dart';
import 'phone_calendar_adder.dart';
import 'url_launcher_calendar_subscriber.dart';

/// What every feature adds to the phone's calendar through.
final calendarAdderProvider = Provider<CalendarAdder>(
  (ref) => const PhoneCalendarAdder(),
);

/// What the calendar feed subscribes the phone's calendar through.
final calendarSubscriberProvider = Provider<CalendarSubscriber>(
  (ref) => const UrlLauncherCalendarSubscriber(),
);
