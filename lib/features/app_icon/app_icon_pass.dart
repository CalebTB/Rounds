import 'package:flutter/foundation.dart';

/// Whether the person may pick an icon: one of their groups having
/// Rounds+ is enough (plus-2 Part B, default 1), whichever group they are
/// looking at.
@immutable
class AppIconPass {
  const AppIconPass({required this.groupName});

  /// Nobody's Rounds+ covers this person: Settings has no App icon row.
  static const none = AppIconPass(groupName: null);

  /// The group whose Rounds+ opens the icons: the selected one when it has
  /// it, otherwise the first of the person's that does. Null with none.
  final String? groupName;

  bool get on => groupName != null;
}
