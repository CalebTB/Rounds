import 'package:flutter/foundation.dart';

/// A cost split evenly, as `add_expense` splits it on the server: each
/// person's share is the total divided by how many are in, rounded down to
/// the cent, and the leftover cents go on the payer's row. The one place
/// the app works shares out, for Add expense's share line and Split the
/// cost's tiles (money-1, Part C), so both show what the server will make.
@immutable
class EvenSplit {
  const EvenSplit({required this.totalCents, required this.count});

  /// The whole cost, in cents.
  final int totalCents;

  /// How many are in, the payer included when they are.
  final int count;

  /// What each person but the payer owes, in cents: 0 with nobody in.
  int get each => count <= 0 ? 0 : totalCents ~/ count;

  /// The cents left over once everyone has [each]: always fewer than
  /// [count].
  int get leftover => count <= 0 ? 0 : totalCents - each * count;

  /// The payer's own share when they are in: [each] and the [leftover].
  int get payerShare => each + leftover;

  /// Whether every share is at least a cent, as the server asks.
  bool get everyonePays => count > 0 && each >= 1;

  /// Every share of [people], in their order, by id: the payer's row
  /// ([payerId]) carries the leftover when they are in.
  Map<String, int> sharesOf(Iterable<String> people, {required String payerId}) {
    assert(people.length == count, 'count is how many people are in');
    return {
      for (final id in people) id: id == payerId ? payerShare : each,
    };
  }

  @override
  bool operator ==(Object other) =>
      other is EvenSplit &&
      other.totalCents == totalCents &&
      other.count == count;

  @override
  int get hashCode => Object.hash(totalCents, count);
}
