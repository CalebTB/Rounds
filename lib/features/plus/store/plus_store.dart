import 'plus_product.dart';
import 'plus_store_event.dart';

/// Where Rounds+ is bought (plus-1): Apple's store on an iPhone.
///
/// What comes of [buy] and [restore] is heard on [events], since it can
/// come much later, or from nobody's tap: an approved Ask to Buy, a
/// renewal. None of it turns Rounds+ on by itself: the server does, and a
/// screen knows from `groupHasPlusProvider`.
abstract interface class PlusStore {
  /// Whether this phone can buy Rounds+ at all. Where it can't, a screen
  /// shows no price and calls nothing else here.
  bool get canBuy;

  /// Asks the store for the two products with these ids. Never throws.
  Future<PlusProducts> products(String yearlyId, String monthlyId);

  /// Opens the store's sheet for [productId], one [products] gave. [token]
  /// is `PassPurchase.token`, handed on unchanged. Completes once the sheet
  /// is gone, and never throws: `cancelled`, `failed` and `waiting` are heard
  /// before it does. When none is, the person paid.
  Future<void> buy(String productId, String token);

  /// Looks for a Rounds+ this Apple account has already paid for. Completes
  /// once what came of it was heard on [events], and never throws.
  Future<void> restore();

  /// Opens the store's own page for the person's subscriptions.
  Future<void> manage();

  /// What the store has to say, for as long as Rounds is open.
  Stream<PlusStoreEvent> get events;
}
