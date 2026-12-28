import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import 'pass_cost.dart';
import 'pass_split_providers.dart';
import 'pass_split_repository.dart';

/// What the signed-in person last paid for one group's Rounds+, as the
/// server last said (`passCostProvider`). Null for anyone who paid nothing.
///
/// It is read when first asked. [readAgain] asks again quietly: what shows
/// stays while it does, and stays when the read fails.
class PassCostController extends AsyncNotifier<PassCost?> {
  PassCostController(this.groupId);

  final String groupId;

  /// Counts what was asked and told, so an older answer landing late never
  /// takes the place of a newer one.
  int _turn = 0;

  @override
  Future<PassCost?> build() {
    // Whoever signs in next reads their own.
    ref.watch(currentPersonProvider.select((person) => person?.id));
    return ref.watch(passSplitRepositoryProvider).cost(groupId);
  }

  /// Asks the server again, quietly.
  Future<void> readAgain() async {
    final turn = ++_turn;
    try {
      final cost = await ref.read(passSplitRepositoryProvider).cost(groupId);
      if (ref.mounted && turn == _turn) state = AsyncData(cost);
    } on PassSplitFailure catch (failure, stack) {
      if (!ref.mounted || turn != _turn || state.hasValue) return;
      state = AsyncError(failure, stack);
    }
  }

  /// This phone changed it to [cost]: it shows at once, before the server
  /// is asked again.
  void changed(PassCost cost) {
    _turn++;
    state = AsyncData(cost);
  }
}
