import 'package:flutter/foundation.dart';

/// Someone on one of Who hasn't's lists (nudges-1, `event_waiting`): who
/// they are, and what the host's tile says about them.
@immutable
class WaitingPerson {
  const WaitingPerson({
    required this.id,
    required this.name,
    this.askedAt,
    this.nudgedAt,
    this.amountCents,
  });

  /// One of `event_waiting`'s list entries.
  factory WaitingPerson.fromJson(Map<String, dynamic> json) => WaitingPerson(
    id: json['user_id'] as String,
    name: json['display_name'] as String? ?? '',
    askedAt: _moment(json['asked_at']),
    nudgedAt: _moment(json['nudged_at']),
    amountCents: (json['amount_cents'] as num?)?.toInt(),
  );

  final String id;

  /// Their first name (`profiles.display_name`). Their face's photo is
  /// read by their id (`AppAvatar.personId`).
  final String name;

  /// When they were last asked to answer: the event made, them joining, or
  /// their last nudge, whichever is latest. Only on No answer yet.
  final DateTime? askedAt;

  /// When anyone last nudged them about the event, or null for never.
  final DateTime? nudgedAt;

  /// What they owe on the event's costs, to anyone. Only on Haven't paid.
  final int? amountCents;

  static DateTime? _moment(Object? value) =>
      value is String ? DateTime.parse(value).toUtc() : null;

  @override
  bool operator ==(Object other) =>
      other is WaitingPerson &&
      other.id == id &&
      other.name == name &&
      other.askedAt == askedAt &&
      other.nudgedAt == nudgedAt &&
      other.amountCents == amountCents;

  @override
  int get hashCode => Object.hash(id, name, askedAt, nudgedAt, amountCents);
}
