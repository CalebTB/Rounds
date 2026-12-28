import 'dart:async';

import '../pass/group_pass.dart';
import '../pass/pass_failure.dart';
import '../pass/pass_repository.dart';
import 'plus_product.dart';
import 'plus_store.dart';
import 'plus_store_event.dart';

/// Apple's store for a debug build, so the way from the Rounds+ row to the
/// thank-you can be walked with no Apple account (plus-1, Decided 13). It
/// has the two real prices and takes no money: a purchase gives the group a
/// test pass, which works only on a server whose test switch is on.
///
/// `scripts/check_release_guards.py` keeps it out of a release build, as it
/// does "Sign in as".
class StandInPlusStore implements PlusStore {
  StandInPlusStore(this._passes, {required String? Function() openGroupId})
    : _openGroupId = openGroupId;

  final PassRepository _passes;

  /// The group whose Buy screen is open: only the server can read a token,
  /// so this is how a purchase here knows its group.
  final String? Function() _openGroupId;

  /// Heard before [buy] is over, as Apple's store is.
  final _events = StreamController<PlusStoreEvent>.broadcast(sync: true);

  @override
  bool get canBuy => true;

  @override
  Future<PlusProducts> products(String yearlyId, String monthlyId) async => (
    yearly: PlusProduct(id: yearlyId, price: r'$24.99', amount: 24.99),
    monthly: PlusProduct(id: monthlyId, price: r'$2.99', amount: 2.99),
  );

  /// The test pass is always a yearly one, whichever was picked.
  @override
  Future<void> buy(String productId, String token) async {
    final groupId = _openGroupId();
    if (groupId == null) return _say(PlusStoreEvent.failed);
    try {
      await _passes.setTestPass(groupId, PassState.active);
    } on PassFailure {
      return _say(PlusStoreEvent.failed);
    }
    _say(PlusStoreEvent.turnedOn);
  }

  @override
  Future<void> restore() async => _say(PlusStoreEvent.nothingToRestore);

  /// There is no subscription to show.
  @override
  Future<void> manage() async {}

  @override
  Stream<PlusStoreEvent> get events => _events.stream;

  void _say(PlusStoreEvent event) {
    if (!_events.isClosed) _events.add(event);
  }

  Future<void> dispose() => _events.close();
}
