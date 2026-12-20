import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import 'data/chip_in_repository.dart';
import 'data/chip_in_repository_provider.dart';

/// A birthday plan's gift chip-in, by the plan's id, or null while nobody
/// has started one (Builds 1). Read again for whoever signs in next: who
/// organises it, and what you marked paid, are the signed-in person's.
final chipInProvider = FutureProvider.autoDispose.family<ChipIn?, String>((
  ref,
  planId,
) {
  ref.watch(currentPersonProvider.select((person) => person?.id));
  return ref.watch(chipInRepositoryProvider).forPlan(planId);
});
