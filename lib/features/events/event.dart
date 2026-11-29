import 'package:flutter/foundation.dart';

import 'event_start.dart';

/// One event in the group, as every member of it can read it: Sprint 2's
/// columns only (decision 3).
@immutable
class Event {
  const Event({
    required this.id,
    required this.groupId,
    required this.creatorId,
    required this.title,
    required this.start,
    required this.secretSanta,
    required this.createdAt,
    this.note,
    this.placeName,
    this.address,
  });

  final String id;
  final String groupId;

  /// Who made it: the host. Only they can change it, and only they see the
  /// More button (decision 11).
  final String creatorId;
  final String title;

  /// The note to guests, or null.
  final String? note;
  final EventStart start;

  /// The place's name, such as "Jordan's place", or null.
  final String? placeName;

  /// The typed address, or null.
  final String? address;

  /// Whether the Secret Santa switch is on: the event has a `secret_santa`
  /// row (decision 2).
  final bool secretSanta;

  /// An exact moment.
  final DateTime createdAt;

  /// Whether [personId] made it.
  bool isHostedBy(String? personId) => personId == creatorId;

  @override
  bool operator ==(Object other) =>
      other is Event &&
      other.id == id &&
      other.groupId == groupId &&
      other.creatorId == creatorId &&
      other.title == title &&
      other.note == note &&
      other.start == start &&
      other.placeName == placeName &&
      other.address == address &&
      other.secretSanta == secretSanta &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(
    id,
    groupId,
    creatorId,
    title,
    note,
    start,
    placeName,
    address,
    secretSanta,
    createdAt,
  );

  @override
  String toString() => 'Event($title, $start)';
}
