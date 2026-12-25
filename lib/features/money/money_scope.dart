import 'package:flutter/foundation.dart';

/// Where money is counted (Sprint 17): one group's events, or, inside a
/// one-off, that one event alone. The money server functions take both,
/// a null group and the event's id for a one-off.
@immutable
class MoneyScope {
  /// Every event in the group with [groupId].
  const MoneyScope.group(String this.groupId) : eventId = null;

  /// The one-off with event [eventId] alone.
  const MoneyScope.event(String this.eventId) : groupId = null;

  final String? groupId;
  final String? eventId;

  @override
  bool operator ==(Object other) =>
      other is MoneyScope &&
      other.groupId == groupId &&
      other.eventId == eventId;

  @override
  int get hashCode => Object.hash(groupId, eventId);

  @override
  String toString() => groupId != null
      ? 'MoneyScope.group($groupId)'
      : 'MoneyScope.event($eventId)';
}
