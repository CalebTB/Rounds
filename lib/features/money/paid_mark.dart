import 'package:flutter/foundation.dart';

import 'balance_side.dart';

/// What one Mark as paid did, kept for its Undo: every unpaid share on one
/// side between the two, across every event, marked paid at one moment
/// (build notes, set 7: paying clears all of them). Only the person who
/// marked it can undo it, and Undo puts back exactly those shares.
@immutable
class PaidMark {
  const PaidMark({
    required this.groupId,
    required this.personId,
    required this.side,
    required this.paidAt,
    required this.amountCents,
    required this.shareCount,
    required this.eventTitles,
  });

  /// The group the shares were marked in: Undo goes back to it.
  final String groupId;

  /// The other person.
  final String personId;

  final BalanceSide side;

  /// The moment the shares were marked, in UTC: what Undo sends back.
  final DateTime paidAt;

  /// The total marked: "$18 for Cabin weekend, marked paid just now."
  final int amountCents;

  /// How many shares it marked.
  final int shareCount;

  /// The events those shares were on, each once, newest cost first.
  final List<String> eventTitles;

  /// Reads `mark_paid`'s answer: `person_id`, `direction`, `paid_at`,
  /// `amount_cents`, `share_count` and `event_titles`, in [groupId].
  ///
  /// Throws a [FormatException] or a [TypeError] for one it can't read.
  factory PaidMark.fromJson(Map<String, dynamic> json, String groupId) =>
      PaidMark(
        groupId: groupId,
        personId: json['person_id'] as String,
        side: BalanceSide.fromWire(json['direction'] as String),
        paidAt: DateTime.parse(json['paid_at'] as String).toUtc(),
        amountCents: (json['amount_cents'] as num).toInt(),
        shareCount: (json['share_count'] as num).toInt(),
        eventTitles: [
          for (final title in (json['event_titles'] as List? ?? const []))
            title as String,
        ],
      );

  @override
  bool operator ==(Object other) =>
      other is PaidMark &&
      other.groupId == groupId &&
      other.personId == personId &&
      other.side == side &&
      other.paidAt == paidAt &&
      other.amountCents == amountCents &&
      other.shareCount == shareCount &&
      listEquals(other.eventTitles, eventTitles);

  @override
  int get hashCode => Object.hash(
    groupId,
    personId,
    side,
    paidAt,
    amountCents,
    shareCount,
    Object.hashAll(eventTitles),
  );
}
