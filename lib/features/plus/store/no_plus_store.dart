import 'plus_product.dart';
import 'plus_store.dart';
import 'plus_store_event.dart';

/// A phone that sells nothing: Android, and every release build until
/// Apple's store is in (plus-1 Part S).
class NoPlusStore implements PlusStore {
  const NoPlusStore();

  @override
  bool get canBuy => false;

  @override
  Future<PlusProducts> products(String yearlyId, String monthlyId) async =>
      (yearly: null, monthly: null);

  @override
  Future<void> buy(String productId, String token) async {}

  @override
  Future<void> restore() async {}

  @override
  Future<void> manage() async {}

  @override
  Stream<PlusStoreEvent> get events => const Stream.empty();
}
