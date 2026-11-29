import 'package:flutter/foundation.dart';

import 'wish_list.dart';

/// Whom the signed-in person gives to, once names are drawn: their own row
/// of `ss_assignments`, the only one they can read.
@immutable
class SantaMatch {
  const SantaMatch({
    required this.receiverId,
    required this.name,
    required this.wish,
  });

  final String receiverId;

  /// Their first name, or null when it can't be read: someone who left the
  /// group after the draw keeps their match (Sprint 3 note, decision 5),
  /// but their profile is no longer readable.
  final String? name;

  /// Their wish list, empty when they haven't written one.
  final WishList wish;

  @override
  bool operator ==(Object other) =>
      other is SantaMatch &&
      other.receiverId == receiverId &&
      other.name == name &&
      other.wish == wish;

  @override
  int get hashCode => Object.hash(receiverId, name, wish);

  @override
  String toString() => 'SantaMatch($receiverId, $name)';
}
