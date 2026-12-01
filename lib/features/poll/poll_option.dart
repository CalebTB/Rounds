import 'package:flutter/foundation.dart';

import '../events/event_start.dart';

/// One day a date poll offers (`date_poll_options`): the day joined with
/// the poll's one time, stored as an exact moment, so each phone reads it
/// on its own clock; or, for a poll with no time, a plain date that reads
/// the same everywhere (Sprint 7).
@immutable
class PollOption {
  const PollOption({required this.id, required this.start});

  final String id;

  /// A [StartsAt] for a poll with a time, a [StartsOn] for one without.
  final EventStart start;

  @override
  bool operator ==(Object other) =>
      other is PollOption && other.id == id && other.start == start;

  @override
  int get hashCode => Object.hash(id, start);

  @override
  String toString() => 'PollOption($id, $start)';
}
