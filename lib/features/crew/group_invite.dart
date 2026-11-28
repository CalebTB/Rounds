import 'package:flutter/foundation.dart';

/// The group's live invite: six characters a friend types on Join or start
/// a group (decision 4), and when it stops working.
@immutable
class GroupInvite {
  const GroupInvite({required this.code, required this.expiresAt});

  /// Upper case, from letters and digits that can't be misread.
  final String code;

  /// An exact moment. A screen shows it in the phone's own time zone.
  final DateTime expiresAt;

  @override
  bool operator ==(Object other) =>
      other is GroupInvite &&
      other.code == code &&
      other.expiresAt == expiresAt;

  @override
  int get hashCode => Object.hash(code, expiresAt);

  @override
  String toString() => 'GroupInvite($code, $expiresAt)';
}
