import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../one_offs/my_one_offs.dart';
import '../my_groups.dart';
import 'group_selector_pill.dart';

/// The group selector for a screen's top bar (`AppTopBar.home`'s and
/// `AppTopBar.tabRoot`'s `selector`), whenever the person has a group or a
/// one-off (Sprint 17), offline from the saved list. With one group it
/// still shows, since its menu's Start or join a group is the way to a
/// second one (Caleb, Dec 8; Sprint 16 kept Home's wordmark until a second
/// group). Null while neither list has loaded, or with neither.
Widget? groupSelectorOf(WidgetRef ref) {
  final groups = ref.watch(myGroupsProvider).value ?? const [];
  final oneOffs = ref.watch(myOneOffsProvider).value ?? const [];
  if (groups.isEmpty && oneOffs.isEmpty) return null;
  return const GroupSelectorPill();
}
