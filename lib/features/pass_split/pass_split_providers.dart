import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/freshness.dart';
import '../../core/config/group_limits_providers.dart';
import '../../core/state/no_retry.dart';
import '../money/money_providers.dart';
import 'pass_cost.dart';
import 'pass_cost_controller.dart';
import 'pass_split_answers.dart';
import 'pass_split_ask.dart';
import 'pass_split_repository.dart';
import 'pass_split_up.dart';
import 'supabase_pass_split_repository.dart';

final passSplitRepositoryProvider = Provider<PassSplitRepository>(
  (ref) => SupabasePassSplitRepository(
    Supabase.instance.client,
    personId: () => ref.read(currentPersonProvider)?.id,
  ),
);

/// What the signed-in person last paid for a group's Rounds+ and its split,
/// by the group's id; null for anyone who paid nothing.
final passCostProvider = AsyncNotifierProvider.autoDispose
    .family<PassCostController, PassCost?, String>(
      PassCostController.new,
      retry: noAutomaticRetry,
    );

/// [passCostProvider] as a page shows it: while that group's split screen
/// is up, what the page showed before it opened (Motion 70). Null while it
/// loads, or when it couldn't be read.
final shownPassCostProvider = Provider.autoDispose.family<PassCost?, String>((
  ref,
  groupId,
) {
  final now = ref.watch(passCostProvider(groupId)).value;
  final up = ref.watch(passSplitUpProvider);
  return up != null && up.groupId == groupId ? up.cost : now;
});

/// Keeps one group's cost current while something watches it
/// (`WhileShown`): it is read again each time a pass or a share changes
/// live, and as each starts listening.
final livePassCostProvider = Provider.autoDispose.family<void, String>((
  ref,
  groupId,
) {
  final cost = passCostProvider(groupId);
  ref.listen(cost, (_, _) {});
  void readAgain(void _) {
    if (ref.mounted && !ref.read(cost).isLoading) {
      ref.read(cost.notifier).readAgain();
    }
  }

  final passes = ref
      .watch(groupLimitsRepositoryProvider)
      .passChanges()
      .listen(readAgain);
  final shares = ref.watch(moneyRepositoryProvider).changes().listen(readAgain);
  ref
    ..onDispose(passes.cancel)
    ..onDispose(shares.cancel);
});

/// The group whose Rounds+ a cost shares out, by the cost's id; null for an
/// event's cost.
final passCostGroupProvider = FutureProvider.autoDispose
    .family<String?, String>(
      (ref, expenseId) =>
          ref.watch(passSplitRepositoryProvider).groupOfCost(expenseId),
      retry: noAutomaticRetry,
    );

/// The signed-in person's charges they haven't answered about, read again
/// for whoever signs in next.
final passSplitAsksProvider = FutureProvider.autoDispose<List<PassSplitAsk>>((
  ref,
) {
  ref.watch(currentPersonProvider.select((person) => person?.id));
  return ref.watch(passSplitRepositoryProvider).asks();
}, retry: noAutomaticRetry);

/// Keeps the asks current while something watches it (`WhileShown`): they
/// are read again as a pass changes live, as a renewal does, when Rounds
/// comes back to the front, and when the day turns.
final livePassSplitAsksProvider = Provider.autoDispose<void>((ref) {
  void readAgain() => ref.invalidate(passSplitAsksProvider);
  ref.listen(freshnessProvider, (_, _) => readAgain());
  final passes = ref
      .watch(groupLimitsRepositoryProvider)
      .passChanges()
      .listen((_) => readAgain());
  ref.onDispose(passes.cancel);
});

/// The charges answered on this phone, and how.
final passSplitAnswersProvider =
    NotifierProvider.autoDispose<
      PassSplitAnswers,
      Map<String, PassSplitAnswer>
    >(PassSplitAnswers.new);

/// The split screen that is up, if any, until it is all the way down.
final passSplitUpProvider =
    NotifierProvider<PassSplitUpController, PassSplitUp?>(
      PassSplitUpController.new,
    );
