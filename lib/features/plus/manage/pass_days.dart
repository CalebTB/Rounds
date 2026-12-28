import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/clock_provider.dart';
import '../../../core/clock/phone_time_zone.dart';
import '../../../core/clock/phone_today.dart';
import '../../../core/clock/time_zone_provider.dart';

/// A pass's days in words, as the phone's calendar reads the moments the
/// server gives. Make one in a build.
class PassDays {
  PassDays.of(BuildContext context, WidgetRef ref)
    : _zone = ref.watch(phoneTimeZoneProvider),
      _thisYear = PhoneToday.of(
        ref.watch(clockProvider),
        ref.watch(phoneTimeZoneProvider),
      ).day.year,
      _locale = Localizations.localeOf(context).toString();

  final PhoneTimeZone _zone;
  final int _thisYear;
  final String _locale;

  /// "Jan 9, 2028", where the day stands alone.
  String full(DateTime moment) =>
      DateFormat.yMMMd(_locale).format(_zone.wallClock(moment));

  /// "Jan 9", where [full] is on the same screen.
  String short(DateTime moment) =>
      DateFormat.MMMd(_locale).format(_zone.wallClock(moment));

  /// "Nov 15", and "Nov 15, 2026" once that isn't this year.
  String past(DateTime moment) =>
      _zone.wallClock(moment).year == _thisYear ? short(moment) : full(moment);
}
