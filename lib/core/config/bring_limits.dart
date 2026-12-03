import 'package:flutter/foundation.dart';

/// The bring list's limits, from `app_config` (Sprint 12, decision 7): a
/// thing's longest name (`slot_label_max_length`) and the most things one
/// event's list holds (`slots_max_per_event`).
///
/// Lengths are counted as the server counts them: in code points, as
/// [EventLimits] are. The app writes no number of its own.
@immutable
class BringLimits {
  const BringLimits({required this.labelMaxLength, required this.maxPerEvent});

  final int labelMaxLength;
  final int maxPerEvent;

  @override
  bool operator ==(Object other) =>
      other is BringLimits &&
      other.labelMaxLength == labelMaxLength &&
      other.maxPerEvent == maxPerEvent;

  @override
  int get hashCode => Object.hash(labelMaxLength, maxPerEvent);

  @override
  String toString() => 'BringLimits($labelMaxLength, $maxPerEvent)';
}
