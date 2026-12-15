import 'package:flutter/foundation.dart';

import 'came_person.dart';

/// The host's offer to split an event's cost (money-1, Build 3): an event
/// they host, over since the end of its day, with no cost yet and someone
/// besides them Going. It stays for 3 days, until they split it, say Not
/// this time, or anyone adds a cost.
@immutable
class SplitOffer {
  const SplitOffer({
    required this.eventId,
    required this.groupId,
    required this.title,
    required this.endsAt,
    required this.came,
  });

  final String eventId;

  /// The event's group; null for a one-off.
  final String? groupId;

  final String title;

  /// The end of the event's day in its time zone, in UTC.
  final DateTime endsAt;

  /// Who came: the host first, then everyone with an account who was
  /// Going.
  final List<CamePerson> came;

  @override
  bool operator ==(Object other) =>
      other is SplitOffer &&
      other.eventId == eventId &&
      other.groupId == groupId &&
      other.title == title &&
      other.endsAt == endsAt &&
      listEquals(other.came, came);

  @override
  int get hashCode =>
      Object.hash(eventId, groupId, title, endsAt, Object.hashAll(came));

  @override
  String toString() => 'SplitOffer($eventId, $title, ${came.length} came)';
}
