import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/setup/setup_gate.dart';
import '../../groups/my_groups.dart';

/// The selected group's name, for the offer's line ("… where things are in
/// The Usuals"), or null when no group is selected or it isn't among the
/// person's groups yet. Waits for the person's groups to land, as they do
/// again after a start or a join. A test puts a name in its place.
final tourOfferGroupProvider = FutureProvider.autoDispose<String?>((ref) async {
  final groupId = ref.watch(currentGroupIdProvider);
  if (groupId == null) return null;
  final groups = await ref.watch(myGroupsProvider.future);
  for (final group in groups) {
    if (group.groupId == groupId) return group.name;
  }
  return null;
});
