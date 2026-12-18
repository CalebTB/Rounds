import 'dart:async';

import '../../../core/theme/timing.dart';
import 'data/chip_in_repository.dart';

/// Runs one chip-in write and says what went wrong, or null once it went
/// through. A write that takes longer than the screens wait for a load
/// (`LoadingTiming.giveUpAfter`) counts as the server not reached.
Future<ChipInProblem?> chipInCall(Future<void> Function() write) async {
  try {
    await write().timeout(LoadingTiming.giveUpAfter);
    return null;
  } on ChipInFailure catch (failure) {
    return failure.problem;
  } on TimeoutException {
    return ChipInProblem.unreachable;
  }
}
