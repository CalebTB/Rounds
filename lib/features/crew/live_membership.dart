import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/state/while_shown.dart';
import 'group_left_check.dart';

/// Around the tabs: while they show and the app is in front, the signed-in
/// person's own memberships are heard live (`liveMembershipProvider`,
/// inside `WhileShown`), so someone the owner removes on another phone
/// leaves the group's screens at once, for Join or start a group (Sprint
/// 8: "A removed member loses the group's events at once on their own
/// phone"). Coming back to the front listens again, and the first signal
/// of a fresh listen checks what changed meanwhile.
class LiveMembership extends ConsumerWidget {
  const LiveMembership({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final personId = ref.watch(currentPersonProvider)?.id;
    if (personId == null) return child;
    return WhileShown(listen: liveMembershipProvider(personId), child: child);
  }
}
