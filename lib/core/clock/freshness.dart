import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'calendar_day.dart';
import 'clock.dart';
import 'clock_provider.dart';
import 'phone_time_zone.dart';
import 'phone_today.dart';
import 'time_zone_provider.dart';

/// A count that goes up each time what a screen shows by the day may have
/// gone stale while the app stayed open: the app came back to the front,
/// or the phone's day turned at midnight (Sprint 2, decision 9: an event
/// is upcoming until its day is over on your phone).
///
/// Screens that list by the day, Events and Home, listen and load again
/// quietly, keeping what they show while they do.
final freshnessProvider = NotifierProvider<Freshness, int>(Freshness.new);

/// [freshnessProvider]'s listener: the app's lifecycle, and a timer to the
/// phone's next midnight, read from the `Clock` and the phone's zone so a
/// test can set both.
class Freshness extends Notifier<int> {
  Timer? _midnight;

  @override
  int build() {
    final clock = ref.watch(clockProvider);
    final zone = ref.watch(phoneTimeZoneProvider);
    final life = AppLifecycleListener(onResume: _stale);
    _untilMidnight(clock, zone);
    ref.onDispose(() {
      _midnight?.cancel();
      life.dispose();
    });
    return 0;
  }

  /// Waits for the start of the phone's next day, then marks the day stale
  /// and waits for the one after.
  ///
  /// The wait is always to a moment still ahead. Where the next day's start
  /// isn't (a zone whose clocks jump over midnight, or a "today" read
  /// before the phone's zone changed), it waits for the first day whose
  /// start is, rather than firing at once and asking again in a loop that
  /// never lets the app run.
  void _untilMidnight(Clock clock, PhoneTimeZone zone) {
    final now = clock.now();
    var day = PhoneToday.of(clock, zone).day;
    DateTime start;
    do {
      day = CalendarDay.of(day.toDateTime().add(const Duration(days: 1)));
      start = zone.momentAt(day);
    } while (!start.isAfter(now));
    _midnight?.cancel();
    _midnight = Timer(start.difference(now), () {
      _stale();
      _untilMidnight(clock, zone);
    });
  }

  void _stale() => state++;
}
