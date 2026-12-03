import 'package:flutter/foundation.dart';

/// One thing on an event's bring list: a row of `slots`. Open until a
/// friend claims it; each person claims at most one thing per event.
@immutable
class Slot {
  const Slot({
    required this.id,
    required this.eventId,
    required this.label,
    required this.addedBy,
    required this.createdAt,
    this.claimedBy,
    this.claimedAt,
  });

  final String id;
  final String eventId;

  /// What's needed, as typed: "Cranberry sauce".
  final String label;

  /// Who put it on the list. They can take it back until a friend claims
  /// it.
  final String addedBy;
  final DateTime createdAt;

  /// Who is bringing it, or null while it is open.
  final String? claimedBy;
  final DateTime? claimedAt;

  bool get isOpen => claimedBy == null;

  /// This thing claimed by [personId] at [at], or opened again for null.
  /// A claim still saving has no [at] yet.
  Slot claimedAs(String? personId, {DateTime? at}) => Slot(
    id: id,
    eventId: eventId,
    label: label,
    addedBy: addedBy,
    createdAt: createdAt,
    claimedBy: personId,
    claimedAt: personId == null ? null : at,
  );

  @override
  bool operator ==(Object other) =>
      other is Slot &&
      other.id == id &&
      other.eventId == eventId &&
      other.label == label &&
      other.addedBy == addedBy &&
      other.createdAt == createdAt &&
      other.claimedBy == claimedBy &&
      other.claimedAt == claimedAt;

  @override
  int get hashCode =>
      Object.hash(id, eventId, label, addedBy, createdAt, claimedBy, claimedAt);

  @override
  String toString() => 'Slot($label, ${claimedBy ?? 'open'})';
}
