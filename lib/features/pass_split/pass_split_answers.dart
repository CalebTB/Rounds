import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/theme.dart';
import 'pass_split_providers.dart';
import 'pass_split_repository.dart';

/// How a renewal was answered on this phone, which says how its card
/// leaves Home, as a split offer's does (Motion 12 · Approve a request).
enum PassSplitAnswer {
  /// Not this time: the card slides off, then its room folds shut.
  notThisTime,

  /// Split: the card folds away.
  split,
}

/// The charges answered on this phone, by their id. Each card goes at once,
/// before the server answers, and an older read of the asks landing late
/// doesn't bring it back: an answered charge is never asked about again.
class PassSplitAnswers extends Notifier<Map<String, PassSplitAnswer>> {
  @override
  Map<String, PassSplitAnswer> build() => const {};

  /// Not this time on [chargeId]. Returns null once it closed, or why it
  /// didn't, and then the card comes back. Gives up after
  /// `LoadingTiming.giveUpAfter`, as `offline`.
  Future<PassSplitFailureKind?> notThisTime(String chargeId) async {
    if (state.containsKey(chargeId)) return null;
    state = {...state, chargeId: PassSplitAnswer.notThisTime};
    try {
      await ref
          .read(passSplitRepositoryProvider)
          .closeAsk(chargeId)
          .timeout(LoadingTiming.giveUpAfter);
      return null;
    } on PassSplitFailure catch (failure) {
      _putBack(chargeId);
      return failure.kind;
    } on TimeoutException {
      _putBack(chargeId);
      return PassSplitFailureKind.offline;
    }
  }

  void _putBack(String chargeId) {
    if (ref.mounted) state = {...state}..remove(chargeId);
  }

  /// [chargeId] was split: its card goes, and the asks are read again.
  void split(String chargeId) {
    state = {...state, chargeId: PassSplitAnswer.split};
    ref.invalidate(passSplitAsksProvider);
  }
}
