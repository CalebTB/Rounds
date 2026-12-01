import 'package:flutter/foundation.dart';

/// How many days a date poll offers, from `app_config` (Sprint 7): at
/// least [minDays] (`poll_min_days`) and at most [maxDays]
/// (`poll_max_days`), checked in the app and again on the server. The
/// app writes no number of its own.
@immutable
class PollLimits {
  const PollLimits({required this.minDays, required this.maxDays});

  final int minDays;
  final int maxDays;

  @override
  bool operator ==(Object other) =>
      other is PollLimits &&
      other.minDays == minDays &&
      other.maxDays == maxDays;

  @override
  int get hashCode => Object.hash(minDays, maxDays);

  @override
  String toString() => 'PollLimits($minDays to $maxDays days)';
}
