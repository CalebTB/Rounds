import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'calendar_adder.dart';
import 'phone_calendar_adder.dart';

/// What every feature adds to the phone's calendar through.
final calendarAdderProvider = Provider<CalendarAdder>(
  (ref) => const PhoneCalendarAdder(),
);
