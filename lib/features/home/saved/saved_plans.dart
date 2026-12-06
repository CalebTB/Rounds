import 'package:flutter/foundation.dart';

import '../../crew/crew_group.dart';
import '../../events/event_summary.dart';
import '../../money/balance.dart';

/// Home's last load, kept on the phone for one person and their group
/// (Sprint 15), so Home opens with no connection: the group, whether it
/// has any event at all, its upcoming events, Balances' money overview
/// when it had one, and when it was saved, for the offline banner's
/// "Saved at 4:12 PM" (MvpHomeOffline).
@immutable
class SavedPlans {
  const SavedPlans({
    required this.personId,
    required this.groupId,
    required this.group,
    required this.hasAnyEvent,
    required this.upcoming,
    required this.savedAt,
    this.money,
  });

  final String personId;
  final String groupId;
  final CrewGroup group;
  final bool hasAnyEvent;
  final List<EventSummary> upcoming;

  /// Balances' money overview, or null when it hadn't loaded.
  final MoneyOverview? money;

  /// When Home's reads landed, on the app's clock.
  final DateTime savedAt;

  /// Whether [other] keeps the same plans, whenever each was saved: Home
  /// doesn't save the same thing twice in a row.
  bool samePlansAs(SavedPlans other) =>
      other.personId == personId &&
      other.groupId == groupId &&
      other.group == group &&
      other.hasAnyEvent == hasAnyEvent &&
      listEquals(other.upcoming, upcoming) &&
      other.money == money;

  @override
  bool operator ==(Object other) =>
      other is SavedPlans && samePlansAs(other) && other.savedAt == savedAt;

  @override
  int get hashCode => Object.hash(
    personId,
    groupId,
    group,
    hasAnyEvent,
    Object.hashAll(upcoming),
    money,
    savedAt,
  );

  @override
  String toString() =>
      'SavedPlans($personId, $groupId, ${upcoming.length} upcoming)';
}
