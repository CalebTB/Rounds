import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/config/group_limits_providers.dart';
import '../pass/pass_providers.dart';

/// Asks the server again for [groupId]'s pass and its limits, quietly:
/// what shows stays meanwhile, and stays when the read fails. Done once
/// both have answered. With nobody signed in it does nothing.
Future<void> readPassAgain(WidgetRef ref, String groupId) async {
  final personId = ref.read(currentPersonProvider)?.id;
  if (personId == null) return;
  final asked = (personId: personId, groupId: groupId);
  await (
    ref.read(groupLimitsOfProvider(asked).notifier).readAgain(),
    ref.read(groupPassOfProvider(asked).notifier).readAgain(),
  ).wait;
}

/// Loads [groupId]'s pass from the start, after a first read that failed:
/// it is on its way again until it answers.
void retryPass(WidgetRef ref, String groupId) {
  final personId = ref.read(currentPersonProvider)?.id;
  if (personId == null) return;
  ref.invalidate(groupPassOfProvider((personId: personId, groupId: groupId)));
}
