import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

import '../../../core/links/link_opener.dart';
import 'apple_notices.dart';
import 'plus_product.dart';
import 'plus_store.dart';
import 'plus_store_event.dart';
import 'purchase_hand_over.dart';

/// Apple's store (plus-1 Part S), through StoreKit 2.
///
/// Every purchase Apple hands the phone goes to the server
/// ([PurchaseHandOver]): one just made, a renewal, an approved Ask to Buy, a
/// refund. They come at any time, so [start] is called once, as Rounds
/// opens.
class StoreKitPlusStore implements PlusStore, InAppPurchase2CallbackAPI {
  StoreKitPlusStore({
    required AppleNotices notices,
    required LinkOpener links,
    Future<void> Function(Duration) wait = Future.delayed,
  }) : _handOver = PurchaseHandOver(notices, wait: wait),
       _links = links;

  final PurchaseHandOver _handOver;
  final LinkOpener _links;

  /// Tells its listeners in the same moment, so what [buy] and [restore]
  /// say is heard before they are over.
  final _events = StreamController<PlusStoreEvent>.broadcast(sync: true);

  /// Apple's page for a person's subscriptions, for when its sheet can't
  /// open.
  static final subscriptionsPage = Uri.https(
    'apps.apple.com',
    '/account/subscriptions',
  );

  /// The package's code for a product that has a purchase nobody finished.
  static const _unfinishedPurchase = 'storekit_duplicate_product_object';

  /// What Apple calls it when a person closes one of its sheets. The
  /// package gives Apple's own word for an error, in the code or the
  /// details.
  static const _closedByPerson = 'userCancelled';

  /// Starts hearing Apple, and sees to what was left unfinished the last
  /// time Rounds was open.
  void start() {
    InAppPurchase2CallbackAPI.setUp(this);
    SK2Transaction.startListeningToTransactions();
    unawaited(_seeToUnfinished());
  }

  Future<void> _seeToUnfinished() async {
    for (final purchase in await _unfinished()) {
      _seeTo(purchase);
    }
  }

  /// Apple has news of a purchase. A sheet that was closed or waits on
  /// somebody comes here too, with nothing signed: [buy] says those itself.
  @override
  void onTransactionsUpdated(List<SK2TransactionMessage> newTransactions) {
    for (final news in newTransactions) {
      final signed = news.receiptData;
      if (signed == null || signed.isEmpty) continue;
      _seeTo((id: news.id, signed: signed));
    }
  }

  void _seeTo(SignedPurchase purchase) =>
      unawaited(_handOver.untilAnswered(purchase, _sayAnswer));

  void _sayAnswer(NoticeAnswer answer) {
    if (answer == NoticeAnswer.held) _say(PlusStoreEvent.turnedOn);
  }

  @override
  bool get canBuy => true;

  @override
  Future<PlusProducts> products(String yearlyId, String monthlyId) async {
    try {
      final sold = {
        for (final product in await SK2Product.products([yearlyId, monthlyId]))
          product.id: PlusProduct(
            id: product.id,
            price: product.displayPrice,
            amount: product.price,
          ),
      };
      return (yearly: sold[yearlyId], monthly: sold[monthlyId]);
    } on Exception {
      return (yearly: null, monthly: null);
    }
  }

  /// Completes once Apple's sheet is gone. When the person paid it says
  /// nothing here: the purchase comes to [onTransactionsUpdated], and
  /// `turnedOn` follows when the server has it.
  @override
  Future<void> buy(String productId, String token) async {
    try {
      final result = await SK2Product.purchase(
        productId,
        options: SK2ProductPurchaseOptions(appAccountToken: token),
      );
      switch (result) {
        case SK2ProductPurchaseResult.pending:
          _say(PlusStoreEvent.waiting);
        case SK2ProductPurchaseResult.userCancelled:
          _say(PlusStoreEvent.cancelled);
        // Whether an unverified one is good is the server's to say.
        case SK2ProductPurchaseResult.success ||
            SK2ProductPurchaseResult.unverified:
          break;
      }
    } on PlatformException catch (error) {
      if (error.code == _unfinishedPurchase) {
        return _alreadyPaid(productId, token);
      }
      _sayError(error);
    } on Exception {
      _say(PlusStoreEvent.failed);
    }
  }

  /// Apple wouldn't open its sheet: a purchase of this product hasn't
  /// reached the server yet. It is sent again now. If it is this very
  /// purchase, the person has paid, and the rest goes as after the sheet;
  /// if not, nothing was bought this time.
  Future<void> _alreadyPaid(String productId, String token) async {
    final paid = await _unfinishedTransactions(productId);
    final same = paid.any(
      (one) => one.appAccountToken?.toLowerCase() == token.toLowerCase(),
    );
    for (final purchase in _signed(paid)) {
      unawaited(_sendNow(purchase));
    }
    if (!same) _say(PlusStoreEvent.failed);
  }

  Future<void> _sendNow(SignedPurchase purchase) async {
    final answer = await _handOver.once(purchase);
    if (answer == NoticeAnswer.unreached) return _seeTo(purchase);
    _sayAnswer(answer);
  }

  /// Asks Apple to bring this phone up to date, which can ask for the
  /// Apple account's password, then sends the server every Rounds+ the
  /// account has now. It says one thing, however many there are.
  @override
  Future<void> restore() async {
    final List<SK2Transaction> owned;
    try {
      await AppStore().sync();
      owned = await SK2Transaction.currentEntitlements();
    } on PlatformException catch (error) {
      return _sayError(error);
    } on Exception {
      return _say(PlusStoreEvent.failed);
    }
    final purchases = _signed(owned);
    final answers = await Future.wait(purchases.map(_handOver.once));
    if (answers.contains(NoticeAnswer.held)) {
      _say(PlusStoreEvent.turnedOn);
    } else if (answers.contains(NoticeAnswer.unreached)) {
      _say(PlusStoreEvent.failed);
    } else {
      _say(PlusStoreEvent.nothingToRestore);
    }
    for (final (n, answer) in answers.indexed) {
      if (answer == NoticeAnswer.unreached) _seeTo(purchases[n]);
    }
  }

  @override
  Future<void> manage() async {
    try {
      await AppStore().showManageSubscriptions();
    } on Exception {
      await _links.open(subscriptionsPage);
    }
  }

  Future<List<SignedPurchase>> _unfinished() async =>
      _signed(await _unfinishedTransactions());

  /// The purchases Apple still waits to hear are finished, of one product
  /// or of all. None when Apple can't say.
  Future<List<SK2Transaction>> _unfinishedTransactions([
    String? productId,
  ]) async {
    try {
      return [
        for (final one in await SK2Transaction.unfinishedTransactions())
          if (productId == null || one.productId == productId) one,
      ];
    } on Exception {
      return const [];
    }
  }

  static List<SignedPurchase> _signed(List<SK2Transaction> transactions) => [
    for (final SK2Transaction(:id, :receiptData) in transactions)
      if (receiptData != null && receiptData.isNotEmpty)
        (id: int.parse(id), signed: receiptData),
  ];

  void _sayError(PlatformException error) => _say(
    '${error.code} ${error.details}'.contains(_closedByPerson)
        ? PlusStoreEvent.cancelled
        : PlusStoreEvent.failed,
  );

  @override
  Stream<PlusStoreEvent> get events => _events.stream;

  void _say(PlusStoreEvent event) {
    if (!_events.isClosed) _events.add(event);
  }

  void dispose() {
    InAppPurchase2CallbackAPI.setUp(null);
    SK2Transaction.stopListeningToTransactions();
    _handOver.close();
    unawaited(_events.close());
  }
}
