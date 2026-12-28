import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

/// Apple's side of `in_app_purchase_storekit`, in memory: it answers the
/// package's own channels as the iPhone half does, so everything on the
/// Dart side is the real thing.
class FakeStoreKit {
  FakeStoreKit() {
    _answer('products', (args) {
      if (offline) throw PlatformException(code: 'storekit2_products_error');
      final asked = args.single! as List<Object?>;
      return [
        for (final product in products)
          if (asked.contains(product.id)) product,
      ];
    });
    _answer('purchase', (args) async {
      final options = args[1]! as SK2ProductPurchaseOptionsMessage;
      bought.add((id: args[0]! as String, token: options.appAccountToken));
      final error = purchaseError;
      if (error != null) throw error;
      final transaction = comesBack;
      if (transaction != null) await say([transaction]);
      return sheet;
    });
    _answer('unfinishedTransactions', (_) => unfinished);
    _answer('currentEntitlements', (_) => owned);
    _answer('finish', (args) {
      finished.add(args.single! as int);
      final error = finishError;
      if (error != null) throw error;
      return null;
    });
    _answer('sync', (_) {
      syncs++;
      final error = syncError;
      if (error != null) throw error;
      return null;
    });
    _answer('showManageSubscriptions', (_) {
      managed++;
      final error = manageError;
      if (error != null) throw error;
      return null;
    });
    _answer('startListeningToTransactions', (_) {
      listening = true;
      return null;
    });
    _answer('stopListeningToTransactions', (_) {
      listening = false;
      return null;
    });
  }

  static const _package = 'dev.flutter.pigeon.in_app_purchase_storekit';
  static const _codec = InAppPurchase2API.pigeonChannelCodec;

  static TestDefaultBinaryMessenger get _phone =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  bool offline = false;
  List<SK2ProductMessage> products = [];

  /// What Apple's sheet ends with, and the purchase it makes, if any.
  SK2ProductPurchaseResultMessage sheet =
      SK2ProductPurchaseResultMessage.success;
  SK2TransactionMessage? comesBack;
  PlatformException? purchaseError;

  /// What nobody has told Apple is finished, and what the account has now.
  List<SK2TransactionMessage> unfinished = [];
  List<SK2TransactionMessage> owned = [];

  PlatformException? finishError;
  PlatformException? syncError;
  PlatformException? manageError;

  final bought = <({String id, String? token})>[];
  final finished = <int>[];
  int syncs = 0;
  int managed = 0;
  bool listening = false;

  /// Apple hands the app [news], as it does at any time.
  Future<void> say(List<SK2TransactionMessage> news) =>
      _phone.handlePlatformMessage(
        '$_package.InAppPurchase2CallbackAPI.onTransactionsUpdated',
        _codec.encodeMessage([news]),
        (_) {},
      );

  void _answer(
    String call,
    FutureOr<Object?> Function(List<Object?> args) reply,
  ) {
    _phone.setMockDecodedMessageHandler<Object?>(
      BasicMessageChannel('$_package.InAppPurchase2API.$call', _codec),
      (message) async {
        try {
          return [await reply(message as List<Object?>? ?? const [])];
        } on PlatformException catch (error) {
          return [error.code, error.message, error.details];
        }
      },
    );
  }
}

/// A product of Apple's.
SK2ProductMessage appleProduct(String id, String words, double price) =>
    SK2ProductMessage(
      id: id,
      displayName: 'Rounds+',
      localizedDescription: '',
      price: price,
      displayPrice: words,
      type: SK2ProductTypeMessage.autoRenewable,
      priceLocale: SK2PriceLocaleMessage(
        currencyCode: 'USD',
        currencySymbol: r'$',
      ),
    );

/// A purchase as Apple hands it over, signed as `signed-<id>`.
SK2TransactionMessage applePurchase(
  int id, {
  String productId = 'plus.1.yearly',
  String? token,
}) => SK2TransactionMessage(
  id: id,
  originalId: id,
  productId: productId,
  appAccountToken: token,
  receiptData: 'signed-$id',
  status: SK2PurchaseStatusMessage.purchased,
);
