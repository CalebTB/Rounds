import 'package:flutter/foundation.dart';

import '../events/rsvp_response.dart';

/// Whether someone on an event is a member of its group (or its host) or a
/// guest from its link (Sprint 17).
enum EventPersonKind { member, guest }

/// One person on an event, as `event_people()` lists them: the host,
/// members who answered, and every guest still on it. Never a birthday.
@immutable
class EventPerson {
  const EventPerson({
    required this.kind,
    required this.displayName,
    required this.isHost,
    this.userId,
    this.guestId,
    this.avatarPath,
    this.answer,
    this.plusOnes = 0,
    this.answeredByLink = false,
    this.venmo,
    this.cashapp,
    this.zelle,
    this.invitedAt,
  });

  final EventPersonKind kind;

  /// Their account, or null for a guest who answered on the web only.
  final String? userId;

  /// Their row among the event's guests, or null for a member.
  final String? guestId;

  final String displayName;

  /// Their profile photo's path in `profile-photos`, or null.
  final String? avatarPath;

  /// Their answer, or null when they haven't answered.
  final RsvpResponse? answer;

  /// The people they bring, past themselves.
  final int plusOnes;

  /// Whether a guest answered on the web, through the link.
  final bool answeredByLink;

  final bool isHost;

  /// Their pay links, for a one-off's Money tab.
  final String? venmo;
  final String? cashapp;
  final String? zelle;

  /// When a guest first answered through the link (their row's
  /// `created_at`), or null for a member, or when the server doesn't say.
  final DateTime? invitedAt;

  /// Whether they have an account: the host, a member, or a guest who
  /// claimed their row. A web guest has none.
  bool get hasAccount => userId != null;

  /// Who they are across reads: their account, else their guest row.
  String get key => userId ?? guestId ?? displayName;

  @override
  bool operator ==(Object other) =>
      other is EventPerson &&
      other.kind == kind &&
      other.userId == userId &&
      other.guestId == guestId &&
      other.displayName == displayName &&
      other.avatarPath == avatarPath &&
      other.answer == answer &&
      other.plusOnes == plusOnes &&
      other.answeredByLink == answeredByLink &&
      other.isHost == isHost &&
      other.venmo == venmo &&
      other.cashapp == cashapp &&
      other.zelle == zelle &&
      other.invitedAt == invitedAt;

  @override
  int get hashCode => Object.hash(
    kind,
    userId,
    guestId,
    displayName,
    avatarPath,
    answer,
    plusOnes,
    answeredByLink,
    isHost,
    venmo,
    cashapp,
    zelle,
    invitedAt,
  );

  @override
  String toString() => 'EventPerson($displayName, ${kind.name})';
}
