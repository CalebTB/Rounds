import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../my_groups.dart';
import 'group_selector_pill.dart';

/// The group selector for a screen's top bar (`AppTopBar.home`'s and
/// `AppTopBar.tabRoot`'s `selector`), whenever the person has a group,
/// offline from the saved list. With one group it still shows, since its
/// menu's Start or join a group is the way to a second one (Caleb, Dec 8;
/// Sprint 16 kept Home's wordmark until a second group). Null while the
/// list hasn't loaded, or with no group.
Widget? groupSelectorOf(WidgetRef ref) {
  final groups = ref.watch(myGroupsProvider).value;
  if (groups == null || groups.isEmpty) return null;
  return const GroupSelectorPill();
}
