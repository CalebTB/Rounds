import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/group_limits_providers.dart';
import '../../core/state/while_shown.dart';

/// Builds with whether the group [groupId] has Rounds+ now, kept current
/// while it shows: a pass's cost outlives the pass, and a line that says
/// people have Rounds+ goes once they don't. Until the phone knows, and
/// with no group, it doesn't.
class GroupPlusNow extends ConsumerWidget {
  const GroupPlusNow({super.key, required this.groupId, required this.builder});

  final String? groupId;
  final Widget Function(BuildContext context, bool hasPlus) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = groupId;
    if (id == null) return builder(context, false);
    return WhileShown(
      listen: liveGroupLimitsProvider(id),
      child: builder(
        context,
        ref.watch(groupHasPlusProvider(id)).value ?? false,
      ),
    );
  }
}
