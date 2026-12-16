import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import 'headcount.dart';
import 'headcount_failure.dart';
import 'headcount_providers.dart';
import 'headcount_repository.dart';

/// One headcount's card state (Chat piece 2, Builds 12 and 15): read once,
/// then read again each time Realtime says it or an answer to it changed,
/// so a friend's answer lands live (Motion 42).
///
/// Your own answer shows at once ([pick]) and is sent; while it is on its
/// way a read can't undo it, and it is read again once it lands. If it
/// didn't go through, your row goes back as it was and the problem is
/// returned for the card to say.
class HeadcountController extends AsyncNotifier<Headcount> {
  HeadcountController(this.key);

  final HeadcountKey key;

  /// Answers and closes still on their way.
  int _sending = 0;

  HeadcountRepository get _repository => ref.read(headcountRepositoryProvider);

  @override
  Future<Headcount> build() {
    ref.listen(
      headcountChangesProvider(key.groupId),
      (_, _) => unawaited(readAgain()),
    );
    return ref.watch(headcountRepositoryProvider).headcount(key.headcountId);
  }

  /// Reads it again, keeping what shows if that fails. Not while your own
  /// answer is on its way: that read comes once it lands.
  Future<void> readAgain() async {
    if (_sending > 0) return;
    try {
      final read = await _repository.headcount(key.headcountId);
      if (ref.mounted && _sending == 0) state = AsyncData(read);
    } on HeadcountFailure {
      // Kept as it shows; the next change or a pull tries again.
    }
  }

  /// A tap on [picked]'s row: answers it, changes your answer to it, or,
  /// when it is your answer already, takes it back. Null once it went
  /// through, or when there is nothing to change.
  Future<HeadcountProblem?> pick(HeadcountAnswer picked) async {
    final shown = state.value;
    final me = ref.read(currentPersonProvider)?.id;
    if (shown == null || me == null || shown.isClosed) return null;
    final was = shown.answerOf(me);
    final next = was == picked ? null : picked;
    state = AsyncData(shown.withAnswer(me, next));
    return _send(
      () => _repository.answer(key.headcountId, next),
      undo: (now) => now.withAnswer(me, was),
    );
  }

  /// Close, for whoever asked: it reads "Closed" at once and takes no
  /// more answers.
  Future<HeadcountProblem?> close() async {
    final shown = state.value;
    if (shown == null || shown.isClosed) return null;
    state = AsyncData(shown.closed(ref.read(clockProvider).now().toUtc()));
    return _send(() => _repository.close(key.headcountId), undo: (_) => shown);
  }

  Future<HeadcountProblem?> _send(
    Future<void> Function() call, {
    required Headcount Function(Headcount now) undo,
  }) async {
    _sending++;
    HeadcountProblem? problem;
    try {
      await call();
    } on HeadcountFailure catch (failure) {
      problem = failure.problem;
      final now = state.value;
      if (ref.mounted && now != null) state = AsyncData(undo(now));
    } finally {
      _sending--;
    }
    if (ref.mounted) await readAgain();
    return problem;
  }
}
