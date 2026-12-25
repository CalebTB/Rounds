import 'package:flutter/foundation.dart';

import 'event_repeat.dart';
import 'event_start.dart';

/// Where an event stands: `events.status`.
enum EventStatus {
  /// A date poll still open (Sprint 7): it has no day yet, only the days
  /// offered (`EventDetail.poll`), until its host picks one.
  polling('polling'),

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
    this.bringListOn = false,
    this.note,
    this.placeName,
    this.address,
    this.status = EventStatus.scheduled,
    this.cancelledAt,
    this.repeat,
    this.timeZone,
    this.seriesId,
    this.circleId,
    this.guestsOn = false,
    this.costPerHeadCents,
  });

  final String id;

  /// Its group, or null for a one-off (Sprint 17), which has none.
  final String? groupId;

  /// Whether it takes guests from its link (`events.guests_on`, Sprint 17):
  /// the group plus guests, and always a one-off.
  final bool guestsOn;

  /// The circle it was made for, or null for the whole group (Sprint 16.5).
  /// Only the circle's people can read an event made for one, and it never
  /// changes after the event is made.
  final String? circleId;

  /// Who made it: the host. Only they can change it, and only they see the
  /// More button (decision 11).
  final String creatorId;
  final String title;

  /// The note to guests, or null.
  final String? note;

  /// When it starts, or null while it has no day: a date poll still open,
  /// or one cancelled before its host picked (Sprint 7). The days offered
  /// are `EventDetail.poll`'s.
  final EventStart? start;

  /// The moment its day is over in its own zone, which the server works
  /// out: it is past from then on (Sprint 5, decision 8). Null exactly
  /// when [start] is.
  final DateTime? endsAt;

  /// The place's name, such as "Jordan's place", or null.
  final String? placeName;

  /// The typed address, or null.
  final String? address;

  /// Whether the Secret Santa switch is on: the event has a `secret_santa`
  /// row (decision 2).
  final bool secretSanta;

  /// Whether the Bring list switch is on (`events.bring_list_on`). Off
  /// hides the list; the server keeps its things (Sprint 12, decision 5).
  final bool bringListOn;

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

  /// The host's estimate of what each person will pay, in whole cents
  /// (`events.cost_per_head_cents`, money-1), or null for none. It is
  /// "about": never a cost or a share, and the split uses what was spent.
  final int? costPerHeadCents;

  /// Whether [personId] made it.
  bool isHostedBy(String? personId) => personId == creatorId;

  bool get isCancelled => status == EventStatus.cancelled;

  /// Whether it is a date poll still open: friends vote on the days
  /// offered until the host picks one (Sprint 7).
  bool get isPolling => status == EventStatus.polling;

  /// Whether it has no day: a poll still open, or one cancelled before a
  /// day was picked.
  bool get hasNoDay => start == null;

  /// [start], for an event known to have a day: what the pages, cards and
  /// lists that never hold a poll read (Past, Up next, Edit, Add to
  /// calendar, Secret Santa). Throws a [StateError] for one with no day.
  EventStart get datedStart =>
      start ?? (throw StateError('$this has no day yet'));

  /// Whether it is over at [now]: its day has ended (decision 8). Never,
  /// for one with no day.
  bool isPastAt(DateTime now) {
    final ends = endsAt;
    return ends != null && !ends.isAfter(now);
  }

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
      other.bringListOn == bringListOn &&
      other.createdAt == createdAt &&
      other.status == status &&
      other.cancelledAt == cancelledAt &&
      other.repeat == repeat &&
      other.timeZone == timeZone &&
      other.seriesId == seriesId &&
      other.circleId == circleId &&
      other.guestsOn == guestsOn &&
      other.costPerHeadCents == costPerHeadCents;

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
    bringListOn,
    createdAt,
    status,
    cancelledAt,
    repeat,
    timeZone,
    seriesId,
    circleId,
    guestsOn,
    costPerHeadCents,
  );

  @override
  String toString() => 'Event($title, $start, ${status.name})';
}
