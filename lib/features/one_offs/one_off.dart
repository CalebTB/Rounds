import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';

/// One of the signed-in person's one-offs, as the group selector lists it
/// (Sprint 17): a row of the server's `my_one_offs()`. A one-off is an
/// event with no group, or, to a claimed guest, a group event they reach
/// alone.
@immutable
class OneOff {
  const OneOff({
    required this.eventId,
    required this.title,
    required this.muted,
    required this.isHost,
    this.startsAt,
    this.startsOn,
    this.timeZone,
    this.endsAt,
    this.cancelled = false,
    this.hostName,
  });

  final String eventId;
  final String title;

  /// Its start: a moment, or a day with no time. Both null for a date
  /// poll, which has no day yet.
  final DateTime? startsAt;
  final CalendarDay? startsOn;

  /// The zone its day is kept in, or null for UTC.
  final String? timeZone;

  /// When its day ends in its own zone (`ends_at`), or null with no day.
  final DateTime? endsAt;

  /// Whether its host cancelled it.
  final bool cancelled;

  /// Whether the person has muted its pushes.
  final bool muted;

  /// Whether the person hosts it; otherwise they are a guest on it.
  final bool isHost;

  /// Its host's name, for a guest's row ("Maya invited you"), or null
  /// when the server doesn't say.
  final String? hostName;

  /// Whether it is over at [now], and so marked Over: cancelled, or its
  /// day has ended in its own zone.
  bool isOverAt(DateTime now) {
    if (cancelled) return true;
    final ends = endsAt;
    return ends != null && !ends.isAfter(now);
  }

  OneOff withMuted(bool value) => OneOff(
    eventId: eventId,
    title: title,
    muted: value,
    isHost: isHost,
    startsAt: startsAt,
    startsOn: startsOn,
    timeZone: timeZone,
    endsAt: endsAt,
    cancelled: cancelled,
    hostName: hostName,
  );

  @override
  bool operator ==(Object other) =>
      other is OneOff &&
      other.eventId == eventId &&
      other.title == title &&
      other.startsAt == startsAt &&
      other.startsOn == startsOn &&
      other.timeZone == timeZone &&
      other.endsAt == endsAt &&
      other.cancelled == cancelled &&
      other.muted == muted &&
      other.isHost == isHost &&
      other.hostName == hostName;

  @override
  int get hashCode => Object.hash(
    eventId,
    title,
    startsAt,
    startsOn,
    timeZone,
    endsAt,
    cancelled,
    muted,
    isHost,
    hostName,
  );

  @override
  String toString() => 'OneOff($title, host: $isHost)';
}
