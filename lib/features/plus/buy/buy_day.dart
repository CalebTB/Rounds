import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/clock/clock_provider.dart';
import '../../../core/clock/phone_time_zone.dart';
import '../../../core/clock/phone_today.dart';
import '../../../core/clock/time_zone_provider.dart';

/// The day the phone's calendar read at [moment], as "Nov 15", with its
/// year once that isn't this year.
String buyDay(BuildContext context, WidgetRef ref, DateTime moment) {
  final zone = ref.watch(phoneTimeZoneProvider);
  final day = zone.dayOf(moment);
  final today = PhoneToday.of(ref.watch(clockProvider), zone).day;
  final locale = Localizations.localeOf(context).toString();
  final format = day.year == today.year
      ? DateFormat.MMMd(locale)
      : DateFormat.yMMMd(locale);
  return format.format(day.toDateTime());
}
