import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../my_groups.dart';
import 'group_selector_pill.dart';

/// The group selector for a screen's top bar (`AppTopBar.home`'s and
/// `AppTopBar.tabRoot`'s `selector`), while the person has more than one
/// group, offline from the saved list; null with one group, so Home keeps
/// its wordmark and a tab shows no row above its title.
Widget? groupSelectorOf(WidgetRef ref) {
  final groups = ref.watch(myGroupsProvider).value;
  if (groups == null || groups.length < 2) return null;
  return const GroupSelectorPill();
}
