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
  void _untilMidnight(Clock clock, PhoneTimeZone zone) {
    final today = PhoneToday.of(clock, zone).day;
    final tomorrow = CalendarDay.of(
      today.toDateTime().add(const Duration(days: 1)),
    );
    final wait = zone.momentAt(tomorrow).difference(clock.now());
    _midnight?.cancel();
    _midnight = Timer(wait.isNegative ? Duration.zero : wait, () {
      _stale();
      _untilMidnight(clock, zone);
    });
  }

  void _stale() => state++;
}
