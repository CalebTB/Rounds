import 'package:flutter/foundation.dart';

import '../../core/pushes/push_kind.dart';
import '../../core/pushes/push_target.dart';
import '../events/event_start.dart';

/// What an event-changed row says moved: its time, its place, or both.
enum InboxChange { time, place }

/// What a row asks of you, when it asks anything: your RSVP to the event,
/// or your answer to its Secret Santa.
enum InboxAsk { rsvp, santa }

/// One row of the bell's list (MvpInbox): what happened, about which
/// event, who did it, and when it was written.
///
/// Its words are snapshots taken when it was written (`notifications.data`),
/// so it reads the same later: the event's [title] and [start] as they
/// were, and the [actorName] of whoever did it. The phone writes the start
/// in its own zone.
@immutable
class InboxItem {
  const InboxItem({
    required this.id,
    required this.kind,
    required this.eventId,
    required this.title,
    required this.start,
    required this.createdAt,
    this.actorId,
    this.actorName,
    this.timeZone,
    this.changed = const {},
    this.lead,
  });

  final String id;
  final PushKind kind;

  /// The event it is about. Tapping the row opens it, or its Secret Santa.
  final String eventId;

  /// Who did it: the host for an event, a nudge or a draw. Null for a
  /// reminder.
  final String? actorId;

  /// Their name when it was written, or null when there is no actor or it
  /// wasn't kept.
  final String? actorName;

  /// The event's title when it was written.
  final String title;

  /// The event's start when it was written.
  final EventStart start;

  /// The event's own zone, as an IANA name.
  final String? timeZone;

  /// For [PushKind.eventChanged]: what moved.
  final Set<InboxChange> changed;

  /// For [PushKind.reminder]: how far ahead it came.
  final ReminderLead? lead;

  /// When it was written, in UTC: after the time you last opened the list
  /// is New.
  final DateTime createdAt;

  /// Where tapping it goes.
  PushTarget get target => PushTarget(kind: kind, eventId: eventId);

  /// What it asks of you until you answer: a new event or a nudge to reply
  /// asks your RSVP, a Secret Santa nudge your answer to it. Null for the
  /// rest, which only tell.
  InboxAsk? get asks => switch (kind) {
    PushKind.eventNew || PushKind.rsvpNudge => InboxAsk.rsvp,
    PushKind.santaNudge => InboxAsk.santa,
    _ => null,
  };

  /// Whether it is New against [seenBefore], when the list was last opened
  /// before this time: written after it, or the list was never opened.
  bool isNewSince(DateTime? seenBefore) =>
      seenBefore == null || createdAt.isAfter(seenBefore);

  @override
  bool operator ==(Object other) =>
      other is InboxItem &&
      other.id == id &&
      other.kind == kind &&
      other.eventId == eventId &&
      other.actorId == actorId &&
      other.actorName == actorName &&
      other.title == title &&
      other.start == start &&
      other.timeZone == timeZone &&
      setEquals(other.changed, changed) &&
      other.lead == lead &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    eventId,
    actorId,
    actorName,
    title,
    start,
    timeZone,
    Object.hashAllUnordered(changed),
    lead,
    createdAt,
  );

  @override
  String toString() => 'InboxItem(${kind.serverName}, $title, $createdAt)';
}
