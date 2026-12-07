import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/theme.dart';
import '../money/balance_side.dart';
import '../money/money_providers.dart';
import '../money/money_repository.dart';
import '../money/paid_mark.dart';

/// The other person and the side being settled: the key a Mark as paid is
/// kept by.
typedef BalanceKey = ({String personId, BalanceSide side});

/// What Mark as paid or Undo is doing.
enum PaidWork { marking, undoing }

/// Where Mark as paid stands on Settle up or Owed to you.
@immutable
class MarkPaidState {
  const MarkPaidState({this.work, this.slow = false, this.mark});

  /// What is on its way, or null.
  final PaidWork? work;

  /// True once [work] has run past `LoadingTiming.quietFor`: its button
  /// takes the loader then, not before (Motion 6, "The button takes the
  /// loader if it's slow").
  final bool slow;

  /// The mark that landed, kept for Undo; while there is one the screen
  /// shows the Paid state (MvpSettlePaid).
  final PaidMark? mark;

  bool get marking => work == PaidWork.marking;
  bool get undoing => work == PaidWork.undoing;

  @override
  bool operator ==(Object other) =>
      other is MarkPaidState &&
      other.work == work &&
      other.slow == slow &&
      other.mark == mark;

  @override
  int get hashCode => Object.hash(work, slow, mark);
}

/// How a Mark as paid or an Undo ended.
enum PaidOutcome {
  /// It landed.
  done,

  /// It didn't get through: no connection, the server refused, or it ran
  /// past `LoadingTiming.giveUpAfter`. Nothing changed on screen.
  failed,

  /// The shares had changed since: marked already, or changed after the
  /// mark. The screen reads them again.
  stale,

  /// Nothing was sent: one was already on its way.
  skipped,
}

/// Marking one side with one person paid.
final markPaidProvider = NotifierProvider.autoDispose
    .family<MarkPaidController, MarkPaidState, BalanceKey>(
      MarkPaidController.new,
    );

/// Marks every unpaid share on [key]'s side paid (`MoneyRepository.
/// markPaid`) and takes it back (`undoPaid`). After each, the overview and
/// the shares are read again.
class MarkPaidController extends Notifier<MarkPaidState> {
  MarkPaidController(this.key);

  final BalanceKey key;
  Timer? _quiet;

  @override
  MarkPaidState build() {
    ref.onDispose(() => _quiet?.cancel());
    return const MarkPaidState();
  }

  MoneyRepository get _money => ref.read(moneyRepositoryProvider);

  void _start(PaidWork work) {
    state = MarkPaidState(work: work, mark: state.mark);
    _quiet?.cancel();
    _quiet = Timer(LoadingTiming.quietFor, () {
      if (ref.mounted && state.work == work) {
        state = MarkPaidState(work: work, slow: true, mark: state.mark);
      }
    });
  }

  void _readAgain() {
    ref.invalidate(moneyOverviewProvider);
    ref.invalidate(balanceItemsProvider(key.personId));
  }

  /// Marks it paid. Done, the Paid state shows.
  Future<PaidOutcome> mark() async {
    if (state.work != null || state.mark != null) return PaidOutcome.skipped;
    final stay = ref.keepAlive();
    _start(PaidWork.marking);
    try {
      final mark = await _money
          .markPaid(key.personId, key.side, moneyGroupIdNow(ref))
          .timeout(LoadingTiming.giveUpAfter);
      if (!ref.mounted) return PaidOutcome.done;
      state = MarkPaidState(mark: mark);
      _readAgain();
      return PaidOutcome.done;
    } on MoneyFailure catch (failure) {
      return _ended(failure.kind == MoneyFailureKind.nothingToMark);
    } on TimeoutException {
      return _ended(false);
    } finally {
      _quiet?.cancel();
      stay.close();
    }
  }

  /// Puts back the shares the mark marked. Done, the shares are read again
  /// before the Paid state goes, so Settle up comes back as it was.
  Future<PaidOutcome> undo() async {
    final mark = state.mark;
    if (state.work != null || mark == null) return PaidOutcome.skipped;
    final stay = ref.keepAlive();
    _start(PaidWork.undoing);
    try {
      await _money.undoPaid(mark).timeout(LoadingTiming.giveUpAfter);
      _readAgain();
      try {
        await ref.read(balanceItemsProvider(key.personId).future);
      } on Object {
        // The screen's own load says so.
      }
      if (ref.mounted) state = const MarkPaidState();
      return PaidOutcome.done;
    } on MoneyFailure catch (failure) {
      final stale = failure.kind == MoneyFailureKind.nothingToMark;
      if (stale && ref.mounted) state = const MarkPaidState();
      return _ended(stale);
    } on TimeoutException {
      return _ended(false);
    } finally {
      _quiet?.cancel();
      stay.close();
    }
  }

  PaidOutcome _ended(bool stale) {
    if (ref.mounted) {
      state = MarkPaidState(mark: state.mark);
      if (stale) _readAgain();
    }
    return stale ? PaidOutcome.stale : PaidOutcome.failed;
  }
}
