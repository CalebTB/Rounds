import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/group_limits_providers.dart';
import '../../../core/theme/theme.dart';
import '../pass/group_pass.dart';
import '../pass/pass_failure.dart';
import '../pass/pass_providers.dart';
import '../pass/pass_purchase.dart';
import '../store/plus_store.dart';
import '../store/plus_store_event.dart';
import '../store/plus_store_providers.dart';
import 'buy_state.dart';

/// One Buy screen, by its group's id, for as long as it is up.
final buyControllerProvider = NotifierProvider.autoDispose
    .family<BuyController, BuyState, String>(BuyController.new);

/// Buys Rounds+ for one group: asks the server what to buy, asks Apple for
/// the prices, opens Apple's sheet, and knows from `groupHasPlusProvider`,
/// and nothing else, that it is on (plus-1 Part B, "How it goes").
///
/// Apple's sheet is over the screen until `PlusStore.buy` completes. When
/// it does with no word that it was cancelled, failed or waits for a
/// parent, the person has paid, and the ten seconds to "You've paid, and
/// it's on its way" start there.
class BuyController extends Notifier<BuyState> {
  BuyController(this.groupId);

  final String groupId;

  PassPurchase? _purchase;

  /// Runs from paying, and from Restore, to when the screen stops waiting.
  Timer? _wait;

  /// Counts the purchases, so one that ends after the next has started
  /// says nothing about it.
  int _tries = 0;

  /// The person has paid on this screen.
  bool _paid = false;

  /// Restore was the last thing pressed. What it finds can turn Rounds+ on
  /// after it said it couldn't, since the phone keeps trying.
  bool _restores = false;

  PlusStore get _store => ref.read(plusStoreProvider);

  @override
  BuyState build() {
    ref.onDispose(() => _wait?.cancel());
    ref.onDispose(_store.events.listen(_heard).cancel);
    ref.listen(groupHasPlusProvider(groupId), (before, now) {
      if (now.value != true || before?.value == true) return;
      unawaited(_isOn(wasOff: before?.value == false));
    });
    return BuyState(
      phase: _store.canBuy ? BuyPhase.selling : BuyPhase.onlyIphone,
    );
  }

  /// The screen is up. Called once, after its first frame.
  Future<void> start() async {
    if (_store.canBuy) return askPrices();
    if (ref.read(groupHasPlusProvider(groupId)).value ?? false) {
      await _showTaken();
    }
  }

  /// Asks the server what to buy, then Apple for its prices: as the screen
  /// opens, and on Try again.
  Future<void> askPrices() async {
    state = state.change(prices: BuyPrices.asking);
    try {
      final purchase = await ref
          .read(passRepositoryProvider)
          .startPurchase(groupId)
          .timeout(LoadingTiming.giveUpAfter);
      if (!ref.mounted) return;
      final products = await _store
          .products(purchase.yearlyId, purchase.monthlyId)
          .timeout(LoadingTiming.giveUpAfter);
      if (!ref.mounted || state.phase != BuyPhase.selling) return;
      if (products.yearly == null && products.monthly == null) {
        return _noPrices(BuyPrices.unreachable, BuyLine.noStore);
      }
      _purchase = purchase;
      state = state.change(
        prices: BuyPrices.here,
        products: products,
        plan: products.yearly == null ? PassPlan.monthly : PassPlan.yearly,
        line: state.line,
      );
    } on PassFailure catch (failure) {
      switch (failure.kind) {
        case PassFailureKind.alreadyOn:
          await _showTaken();
        case PassFailureKind.noSlot:
          _noPrices(BuyPrices.refused, BuyLine.failed);
        case PassFailureKind.offline ||
            PassFailureKind.refused ||
            PassFailureKind.notAMember ||
            PassFailureKind.testOff:
          _noPrices(BuyPrices.unreachable, BuyLine.noStore);
      }
    } on TimeoutException {
      _noPrices(BuyPrices.unreachable, BuyLine.noStore);
    }
  }

  void _noPrices(BuyPrices prices, BuyLine line) {
    if (!ref.mounted || state.phase != BuyPhase.selling) return;
    state = state.change(prices: prices, line: line);
  }

  void pick(PassPlan plan) {
    if (state.phase != BuyPhase.selling || state.productOf(plan) == null) {
      return;
    }
    state = state.change(plan: plan);
  }

  /// Opens Apple's sheet for the plan picked.
  Future<void> buy() async {
    final product = state.picked;
    final purchase = _purchase;
    if (state.phase != BuyPhase.selling ||
        state.restoring ||
        product == null ||
        purchase == null) {
      return;
    }
    final mine = ++_tries;
    _restores = false;
    state = state.change(phase: BuyPhase.paying);
    await _store.buy(product.id, purchase.token);
    if (!ref.mounted || mine != _tries || state.phase != BuyPhase.paying) {
      return;
    }
    _hasPaid();
  }

  /// Asks Apple what this account has already paid for.
  Future<void> restore() async {
    final busy = switch (state.phase) {
      BuyPhase.selling || BuyPhase.slow || BuyPhase.waiting => state.restoring,
      BuyPhase.paying ||
      BuyPhase.taken ||
      BuyPhase.onlyIphone ||
      BuyPhase.thanks => true,
    };
    if (busy) return;
    _restores = true;
    state = state.change(restoring: true);
    await _store.restore();
    if (!ref.mounted || !state.restoring) return;
    // What it found may be for another group, or on its way to this one.
    _readAgain();
    _waitThen(() {
      if (state.restoring) _restoreSaid(BuyLine.noneFound);
    });
  }

  void _restoreSaid(BuyLine? line) {
    // Someone whose purchase is on its way isn't told there is nothing.
    final contradicts =
        line == BuyLine.noneFound && state.phase != BuyPhase.selling;
    state = state.change(restoring: false, line: contradicts ? null : line);
  }

  void _hasPaid() {
    if (_paid) return;
    _paid = true;
    _waitThen(() {
      _readAgain();
      if (state.phase == BuyPhase.paying) {
        state = state.change(phase: BuyPhase.slow);
      }
    });
  }

  void _waitThen(void Function() then) {
    _wait?.cancel();
    _wait = Timer(LoadingTiming.giveUpAfter, then);
  }

  /// What the store says, from this screen's buttons or from nobody's tap.
  void _heard(PlusStoreEvent event) {
    if (state.restoring) {
      switch (event) {
        case PlusStoreEvent.turnedOn:
          _readAgain();
        case PlusStoreEvent.nothingToRestore:
          _restoreSaid(BuyLine.noneFound);
        case PlusStoreEvent.failed:
          _restoreSaid(BuyLine.noStore);
        case PlusStoreEvent.cancelled:
          _restoreSaid(null);
        case PlusStoreEvent.waiting:
          break;
      }
      return;
    }
    final buying = switch (state.phase) {
      BuyPhase.paying || BuyPhase.slow || BuyPhase.waiting => true,
      BuyPhase.selling ||
      BuyPhase.taken ||
      BuyPhase.onlyIphone ||
      BuyPhase.thanks => false,
    };
    switch (event) {
      case PlusStoreEvent.turnedOn:
        _readAgain();
        if (state.phase == BuyPhase.paying) _hasPaid();
      case PlusStoreEvent.waiting when buying:
        _stopBuying(BuyPhase.waiting);
      case PlusStoreEvent.cancelled when buying:
        _stopBuying(BuyPhase.selling);
      case PlusStoreEvent.failed when buying:
        _stopBuying(BuyPhase.selling, line: BuyLine.failed);
      case PlusStoreEvent.waiting ||
          PlusStoreEvent.cancelled ||
          PlusStoreEvent.failed ||
          PlusStoreEvent.nothingToRestore:
        break;
    }
  }

  void _stopBuying(BuyPhase phase, {BuyLine? line}) {
    _wait?.cancel();
    _paid = false;
    state = state.change(phase: phase, line: line);
  }

  /// Reads whether the group has Rounds+ again now, rather than when the
  /// news of it arrives by itself.
  void _readAgain() {
    ref
      ..invalidate(liveGroupLimitsProvider(groupId))
      ..invalidate(liveGroupPassProvider(groupId));
  }

  /// The group has Rounds+. Whose it is decides what shows. [wasOff] when
  /// it turned on under this screen, rather than being on all along.
  Future<void> _isOn({required bool wasOff}) async {
    if (_settled) return;
    final pass = await _readPass();
    if (!ref.mounted || _settled) return;
    final mine = pass?.isBuyer ?? _paid;
    if (_restores && !_paid && (pass?.isBuyer ?? state.restoring)) {
      state = state.change(restoring: false, restored: true);
    } else if (mine && (_paid || wasOff) && _store.canBuy) {
      state = state.change(
        phase: BuyPhase.thanks,
        pass: pass,
        restoring: false,
      );
    } else if (_paid && pass != null) {
      // Someone else's turned on in the moment this person paid: never
      // "nothing to pay", but the way to help.
      state = state.change(phase: BuyPhase.slow, restoring: false);
    } else {
      state = state.change(phase: BuyPhase.taken, pass: pass, restoring: false);
    }
    _wait?.cancel();
  }

  bool get _settled =>
      state.restored ||
      state.phase == BuyPhase.thanks ||
      state.phase == BuyPhase.taken;

  Future<void> _showTaken() async {
    final pass = await _readPass();
    if (!ref.mounted || _settled) return;
    state = state.change(phase: BuyPhase.taken, pass: pass);
  }

  /// The latest answer, not the one the phone keeps. Null when there is
  /// none.
  Future<GroupPass?> _readPass() async {
    try {
      final pass = await ref
          .read(passRepositoryProvider)
          .pass(groupId)
          .timeout(LoadingTiming.giveUpAfter);
      return pass.state.isOn ? pass : null;
    } on PassFailure {
      return null;
    } on TimeoutException {
      return null;
    }
  }
}
