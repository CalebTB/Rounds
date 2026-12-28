import 'plus_product.dart';
import 'plus_store.dart';
import 'plus_store_event.dart';

/// A phone that sells nothing: Android.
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
