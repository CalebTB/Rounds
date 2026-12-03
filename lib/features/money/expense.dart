import 'package:flutter/foundation.dart';

/// One person's part of a cost (`expense_shares`). The payer's own row is
/// born paid and carries any leftover cent.
@immutable
class ExpenseShare {
  const ExpenseShare({
    required this.personId,
    this.name,
    required this.amountCents,
    required this.paidAt,
    required this.markedBy,
  });

  final String personId;

  /// Their first name, read even after they left the group
  /// (`expense_people`); null where only the ids were read (the event
  /// page's Costs card), and the screen finds the name in the crew.
  final String? name;

  final int amountCents;

  /// When it was marked paid, in UTC; null while it is owed.
  final DateTime? paidAt;

  /// Who marked it paid: the person who owed it, or the payer. Null while
  /// it is owed.
  final String? markedBy;

  bool get paid => paidAt != null;

  @override
  bool operator ==(Object other) =>
      other is ExpenseShare &&
      other.personId == personId &&
      other.name == name &&
      other.amountCents == amountCents &&
      other.paidAt == paidAt &&
      other.markedBy == markedBy;

  @override
  int get hashCode =>
      Object.hash(personId, name, amountCents, paidAt, markedBy);
}

/// One cost on an event (`expenses`), with everyone's share. Whoever added
/// it paid it; it is split evenly between the people who are in.
@immutable
class Expense {
  const Expense({
    required this.id,
    required this.eventId,
    required this.eventTitle,
    required this.payerId,
    required this.amountCents,
    required this.note,
    required this.createdAt,
    required this.shares,
  });

  final String id;
  final String eventId;

  /// The event's title, for "Friendsgiving · $96".
  final String eventTitle;

  final String payerId;

  /// The whole cost, in whole cents.
  final int amountCents;

  /// What it was for: "Groceries".
  final String note;

  /// When it was added, in UTC: Activity is newest first.
  final DateTime createdAt;

  /// Everyone who is in, the payer included when they are.
  final List<ExpenseShare> shares;

  /// How many it is split between: "split 6 ways".
  int get splitCount => shares.length;

  /// The share everyone but the payer owes: the smallest share, since the
  /// leftover cent sits on the payer's row.
  int get eachCents => shares.isEmpty
      ? 0
      : shares.map((s) => s.amountCents).reduce((a, b) => a < b ? a : b);

  /// The share of [personId], or null when they aren't in.
  ExpenseShare? shareOf(String personId) {
    for (final share in shares) {
      if (share.personId == personId) return share;
    }
    return null;
  }

  /// Whether anyone but the payer has paid: from then on nobody can change
  /// or delete it.
  bool get locked => shares.any((s) => s.personId != payerId && s.paid);

  /// Whether every share is paid: "Paid", "Settled".
  bool get settled => shares.every((s) => s.paid);

  /// What is still owed on it, in cents.
  int get unpaidCents =>
      shares.where((s) => !s.paid).fold(0, (sum, s) => sum + s.amountCents);

  @override
  bool operator ==(Object other) =>
      other is Expense &&
      other.id == id &&
      other.eventId == eventId &&
      other.eventTitle == eventTitle &&
      other.payerId == payerId &&
      other.amountCents == amountCents &&
      other.note == note &&
      other.createdAt == createdAt &&
      listEquals(other.shares, shares);

  @override
  int get hashCode => Object.hash(
    id,
    eventId,
    eventTitle,
    payerId,
    amountCents,
    note,
    createdAt,
    Object.hashAll(shares),
  );
}
