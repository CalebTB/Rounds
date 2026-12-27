import 'package:flutter/foundation.dart';

/// One of the two things Apple sells for a group, as Apple describes it.
@immutable
class PlusProduct {
  const PlusProduct({
    required this.id,
    required this.price,
    required this.amount,
  });

  final String id;

  /// Apple's own words for the price, in the person's country and money,
  /// such as "$24.99". Shown as they are, never put together here.
  final String price;

  /// The same price as a number, in the same money, for working out what
  /// yearly saves over monthly. Never shown.
  final double amount;

  @override
  bool operator ==(Object other) =>
      other is PlusProduct &&
      other.id == id &&
      other.price == price &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(id, price, amount);

  @override
  String toString() => 'PlusProduct($id, $price)';
}

/// The two products for one group. One is null when Apple doesn't have it,
/// and both are when Apple can't be reached.
typedef PlusProducts = ({PlusProduct? yearly, PlusProduct? monthly});
