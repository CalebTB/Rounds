import 'package:flutter/foundation.dart';

/// Two people who can't draw each other, in either direction: one of the
/// host's pairs (`ss_exclusions`). The same two in either order are the
/// same pair.
@immutable
class SantaPair {
  const SantaPair(this.a, this.b);

  /// The two people's ids. Which is which means nothing.
  final String a;
  final String b;

  /// The two ids, the smaller first: how the server stores a pair.
  (String, String) get ordered => a.compareTo(b) <= 0 ? (a, b) : (b, a);

  @override
  bool operator ==(Object other) =>
      other is SantaPair && other.ordered == ordered;

  @override
  int get hashCode => ordered.hashCode;

  @override
  String toString() => 'SantaPair($a, $b)';
}
