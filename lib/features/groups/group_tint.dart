import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/widgets.dart';
import 'my_groups.dart';

/// The tint of [groupId]'s letter tile: its place among the person's
/// groups, oldest joined first, the same in the selector, Your groups, the
/// Crew card and Manage group (Sprint 16). Lavender for a group they aren't
/// in, or before their groups are read.
GroupTileTint groupTintOf(WidgetRef ref, String? groupId) {
  if (groupId == null) return GroupTileTint.lavender;
  final groups = ref.watch(myGroupsProvider).value ?? const [];
  final index = groups.indexWhere((g) => g.groupId == groupId);
  return index < 0 ? GroupTileTint.lavender : GroupTileTint.forIndex(index);
}
