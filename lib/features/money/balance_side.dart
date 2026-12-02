/// Which way money is owed between the signed-in person and someone else
/// (`mark_paid`'s and `balance_items`' `direction`).
enum BalanceSide {
  /// The signed-in person owes them: their shares on costs the other paid
  /// (Settle up).
  youOwe('i_owe'),

  /// They owe the signed-in person: their shares on costs the signed-in
  /// person paid (Owed to you).
  owedToYou('they_owe');

  const BalanceSide(this.wire);

  /// The side as the server names it.
  final String wire;

  /// The side the server named [wire].
  ///
  /// Throws a [FormatException] for one it doesn't know.
  static BalanceSide fromWire(String wire) => values.firstWhere(
    (side) => side.wire == wire,
    orElse: () => throw FormatException('Unknown balance side', wire),
  );
}
