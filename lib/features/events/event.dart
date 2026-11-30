import 'package:flutter/foundation.dart';

import 'event_repeat.dart';
import 'event_start.dart';

/// Where an event stands: `events.status`.
enum EventStatus {
  scheduled('scheduled'),

  /// Its host called it off. It stays, struck through, and can't be
  /// answered or changed (Sprint 5).
  cancelled('cancelled');

  const EventStatus(this.wireName);

  final String wireName;

  /// The status [wireName] stores. Throws a [FormatException] for any
  /// other text.
  static EventStatus fromWire(String wireName) {
    for (final status in values) {
      if (status.wireName == wireName) return status;
    }
    throw FormatException('Not an event status', wireName);
  }
}

/// One event in the group, as every member of it can read it.
@immutable
class Event {
  const Event({
    required this.id,
    required this.groupId,
    required this.creatorId,
    required this.title,
    required this.start,
    required this.endsAt,
    required this.secretSanta,
    required this.createdAt,
    this.note,
    this.placeName,
    this.address,
    this.status = EventStatus.scheduled,
    this.cancelledAt,
    this.repeat,
    this.timeZone,
    this.seriesId,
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

  /// The moment its day is over in its own zone, which the server works
  /// out: it is past from then on (Sprint 5, decision 8).
  final DateTime endsAt;

  /// The place's name, such as "Jordan's place", or null.
  final String? placeName;

  /// The typed address, or null.
  final String? address;

  /// Whether the Secret Santa switch is on: the event has a `secret_santa`
  /// row (decision 2).
  final bool secretSanta;

  /// An exact moment.
  final DateTime createdAt;

  final EventStatus status;

  /// When it was cancelled; set exactly when [status] is cancelled.
  final DateTime? cancelledAt;

  /// How often it repeats, or null for Never.
  final EventRepeat? repeat;

  /// The IANA name of the zone of the phone that made or last edited it.
  final String? timeZone;

  /// The first event's id, shared by every event of a repeat; null until
  /// it first gets a repeat.
  final String? seriesId;

  /// Whether [personId] made it.
  bool isHostedBy(String? personId) => personId == creatorId;

  bool get isCancelled => status == EventStatus.cancelled;

  /// Whether it is over at [now]: its day has ended (decision 8).
  bool isPastAt(DateTime now) => !endsAt.isAfter(now);

  @override
  bool operator ==(Object other) =>
      other is Event &&
      other.id == id &&
      other.groupId == groupId &&
      other.creatorId == creatorId &&
      other.title == title &&
      other.note == note &&
      other.start == start &&
      other.endsAt == endsAt &&
      other.placeName == placeName &&
      other.address == address &&
      other.secretSanta == secretSanta &&
      other.createdAt == createdAt &&
      other.status == status &&
      other.cancelledAt == cancelledAt &&
      other.repeat == repeat &&
      other.timeZone == timeZone &&
      other.seriesId == seriesId;

  @override
  int get hashCode => Object.hash(
    id,
    groupId,
    creatorId,
    title,
    note,
    start,
    endsAt,
    placeName,
    address,
    secretSanta,
    createdAt,
    status,
    cancelledAt,
    repeat,
    timeZone,
    seriesId,
  );

  @override
  String toString() => 'Event($title, $start, ${status.name})';
}
