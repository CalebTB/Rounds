import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:rounds/features/plus/store/no_plus_store.dart';
import 'package:rounds/features/plus/store/plus_product.dart';
import 'package:rounds/features/plus/store/plus_store.dart';
import 'package:rounds/features/plus/store/plus_store_event.dart';

/// Apple's store in memory, with the two real prices. It says nothing by
/// itself: a test sends what the store would with [say].
///
/// With [canBuy] false it is a phone that sells nothing. [yearly] and
/// [monthly] set to null are products Apple doesn't have.
class FakePlusStore implements PlusStore {
  FakePlusStore({this.canBuy = true});

  @override
  bool canBuy;

  ({String price, double amount})? yearly = (price: r'$24.99', amount: 24.99);
  ({String price, double amount})? monthly = (price: r'$2.99', amount: 2.99);

  /// Every purchase asked for, in order.
  final bought = <({String productId, String token})>[];
  int restores = 0;
  int managed = 0;

  final _events = StreamController<PlusStoreEvent>.broadcast(sync: true);

  void say(PlusStoreEvent event) => _events.add(event);

  @override
  Future<PlusProducts> products(String yearlyId, String monthlyId) async => (
    yearly: _product(yearlyId, yearly),
    monthly: _product(monthlyId, monthly),
  );

  static PlusProduct? _product(
    String id,
    ({String price, double amount})? sold,
  ) => sold == null
      ? null
      : PlusProduct(id: id, price: sold.price, amount: sold.amount);

  @override
  Future<void> buy(String productId, String token) async =>
      bought.add((productId: productId, token: token));

  @override
  Future<void> restore() async => restores++;

  @override
  Future<void> manage() async => managed++;

  @override
  Stream<PlusStoreEvent> get events => _events.stream;
}

/// The phone's own store as it is before Apple has any product: on an iPhone
/// one with nothing in it, so a debug build's stand-in sells; on Android
/// none.
PlusStore phoneStoreWithNothing() => defaultTargetPlatform == TargetPlatform.iOS
    ? (FakePlusStore()
        ..yearly = null
        ..monthly = null)
    : const NoPlusStore();
