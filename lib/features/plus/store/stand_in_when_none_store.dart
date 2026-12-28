import 'dart:async';

import 'plus_product.dart';
import 'plus_store.dart';
import 'plus_store_event.dart';

/// Apple's store with a stand-in behind it, for a debug build (plus-1 Part
/// S): when Apple has neither product, as on a simulator or before they
/// exist, the stand-in sells instead. Which one it is is settled each time
/// the products are asked for, as the Buy screen does first.
///
/// `plusStoreProvider` never builds one in a release build.
class StandInWhenNoneStore implements PlusStore {
  StandInWhenNoneStore({required PlusStore apple, required PlusStore standIn})
    : _apple = apple,
      _standIn = standIn {
    for (final store in [_apple, _standIn]) {
      _heard.add(store.events.listen(_events.add));
    }
  }

  final PlusStore _apple;
  final PlusStore _standIn;

  late PlusStore _selling = _apple;

  /// Hands an event on in the same moment, so one said before `buy` is over
  /// is also heard before it.
  final _events = StreamController<PlusStoreEvent>.broadcast(sync: true);
  final _heard = <StreamSubscription<PlusStoreEvent>>[];

  @override
  bool get canBuy => _apple.canBuy;

  @override
  Future<PlusProducts> products(String yearlyId, String monthlyId) async {
    final sold = await _apple.products(yearlyId, monthlyId);
    final none = sold.yearly == null && sold.monthly == null;
    _selling = none ? _standIn : _apple;
    return none ? _standIn.products(yearlyId, monthlyId) : sold;
  }

  @override
  Future<void> buy(String productId, String token) =>
      _selling.buy(productId, token);

  @override
  Future<void> restore() => _selling.restore();

  /// Always Apple's: the page opens with no product to sell.
  @override
  Future<void> manage() => _apple.manage();

  @override
  Stream<PlusStoreEvent> get events => _events.stream;

  Future<void> dispose() async {
    await Future.wait([for (final one in _heard) one.cancel()]);
    await _events.close();
  }
}
