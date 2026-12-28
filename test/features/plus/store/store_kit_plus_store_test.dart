// Apple's store against a fake of Apple's side of the package (plus-1 Part
// S, "Done when"): what each thing Apple does turns into, and that Apple is
// never told a purchase is finished before the server has it. Nothing here
// reaches Apple; the piece's close does that on a real iPhone.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart'
    show SK2ProductPurchaseResultMessage;
import 'package:rounds/features/plus/store/apple_notices.dart';
import 'package:rounds/features/plus/store/plus_store_event.dart';
import 'package:rounds/features/plus/store/store_kit_plus_store.dart';

import '../../../support/fake_apple_notices.dart';
import '../../../support/fake_link_opener.dart';
import '../../../support/fake_store_kit.dart';

const yearly = 'plus.1.yearly';
const monthly = 'plus.1.monthly';
const token = '00000000-0000-4000-8000-00000000000a';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeStoreKit apple;
  late FakeAppleNotices server;
  late FakeLinkOpener links;
  late StoreKitPlusStore store;
  late List<PlusStoreEvent> said;

  /// The waits between tries. Each one ends when the test completes it.
  late List<(Duration, Completer<void>)> waits;

  setUp(() {
    apple = FakeStoreKit()
      ..products = [
        appleProduct(yearly, r'$24.99', 24.99),
        appleProduct(monthly, r'$2.99', 2.99),
      ];
    server = FakeAppleNotices();
    links = FakeLinkOpener();
    waits = [];
    said = [];
    store = StoreKitPlusStore(
      notices: server,
      links: links,
      wait: (time) {
        final over = Completer<void>();
        waits.add((time, over));
        return over.future;
      },
    );
    store.events.listen(said.add);
    addTearDown(store.dispose);
  });

  Future<void> open() async {
    store.start();
    await pumpEventQueue();
  }

  group('the products', () {
    test("are Apple's, in Apple's own words", () async {
      final sold = await store.products(yearly, monthly);
      expect((sold.yearly!.id, sold.yearly!.price), (yearly, r'$24.99'));
      expect((sold.monthly!.id, sold.monthly!.amount), (monthly, 2.99));
      expect(store.canBuy, isTrue);
    });

    test("leave out one Apple doesn't have", () async {
      apple.products.removeLast();
      final sold = await store.products(yearly, monthly);
      expect(sold.yearly, isNotNull);
      expect(sold.monthly, isNull);
    });

    test("are none when Apple can't be reached", () async {
      apple.offline = true;
      expect(await store.products(yearly, monthly), (
        yearly: null,
        monthly: null,
      ));
    });
  });

  group('buying', () {
    test('hands Apple the token unchanged, the server what Apple signed, '
        'and turns on once the server has it', () async {
      await open();
      apple.comesBack = applePurchase(7, token: token.toUpperCase());
      await store.buy(yearly, token);
      await pumpEventQueue();
      expect(apple.bought, [(id: yearly, token: token)]);
      expect(server.sent, ['signed-7']);
      expect(apple.finished, [7]);
      expect(said, [PlusStoreEvent.turnedOn]);
    });

    test('is over when the sheet is gone, however slow the server is, and '
        "nothing is finished with Apple before the server's answer", () async {
      await open();
      apple.comesBack = applePurchase(7);
      server.slow = Completer();
      await store.buy(yearly, token);
      await pumpEventQueue();
      expect(server.sent, ['signed-7']);
      expect(apple.finished, isEmpty);
      expect(said, isEmpty);

      server.slow!.complete();
      await pumpEventQueue();
      expect(apple.finished, [7]);
      expect(said, [PlusStoreEvent.turnedOn]);
    });

    test("turns on when Apple's own notice got there first", () async {
      await open();
      server.answers.add(NoticeAnswer.held);
      apple.comesBack = applePurchase(7);
      await store.buy(yearly, token);
      await pumpEventQueue();
      expect(said, [PlusStoreEvent.turnedOn]);
    });

    test('says a closed sheet and a parent to ask before it is over', () async {
      await open();
      apple.sheet = SK2ProductPurchaseResultMessage.userCancelled;
      await store.buy(yearly, token);
      expect(said, [PlusStoreEvent.cancelled]);

      apple.sheet = SK2ProductPurchaseResultMessage.pending;
      await store.buy(yearly, token);
      expect(said, [PlusStoreEvent.cancelled, PlusStoreEvent.waiting]);
      expect(server.sent, isEmpty);
    });

    test('an approved Ask to Buy turns on when it comes, much later', () async {
      await open();
      apple.sheet = SK2ProductPurchaseResultMessage.pending;
      await store.buy(yearly, token);
      await pumpEventQueue();
      await apple.say([applePurchase(8, token: token)]);
      await pumpEventQueue();
      expect(server.sent, ['signed-8']);
      expect(apple.finished, [8]);
      expect(said, [PlusStoreEvent.waiting, PlusStoreEvent.turnedOn]);
    });

    test("fails when Apple says it didn't work", () async {
      await open();
      apple.purchaseError = PlatformException(
        code: 'networkError(Error Domain=NSURLErrorDomain)',
      );
      await store.buy(yearly, token);
      await pumpEventQueue();
      expect(said, [PlusStoreEvent.failed]);
    });

    test('an error that is only a closed sheet is a cancel', () async {
      await open();
      apple.purchaseError = PlatformException(code: 'userCancelled');
      await store.buy(yearly, token);
      await pumpEventQueue();
      expect(said, [PlusStoreEvent.cancelled]);
    });
  });

  group('a purchase nobody finished', () {
    setUp(() {
      apple.purchaseError = PlatformException(
        code: 'storekit_duplicate_product_object',
      );
    });

    test('of this very group is sent again, not called a failure', () async {
      await open();
      apple.unfinished = [applePurchase(7, token: token.toUpperCase())];
      await store.buy(yearly, token);
      await pumpEventQueue();
      expect(server.sent, ['signed-7']);
      expect(apple.finished, [7]);
      expect(said, [PlusStoreEvent.turnedOn]);
    });

    test(
      'of another group is sent again, and this one bought nothing',
      () async {
        await open();
        apple.unfinished = [
          applePurchase(6, productId: monthly, token: 'another'),
          applePurchase(7, token: 'another'),
        ];
        await store.buy(yearly, token);
        await pumpEventQueue();
        expect(server.sent, ['signed-7']);
        expect(said, contains(PlusStoreEvent.failed));
      },
    );
  });

  group('with nobody on the Buy screen', () {
    test(
      'Apple is heard from the moment Rounds opens, until it closes',
      () async {
        expect(apple.listening, isFalse);
        await open();
        expect(apple.listening, isTrue);
        store.dispose();
        await pumpEventQueue();
        expect(apple.listening, isFalse);
      },
    );

    test('a renewal reaches the server', () async {
      await open();
      await apple.say([applePurchase(9)]);
      await pumpEventQueue();
      expect(server.sent, ['signed-9']);
      expect(apple.finished, [9]);
    });

    test('what was left unfinished is sent as Rounds opens, once, though '
        'Apple hands it over twice', () async {
      apple.unfinished = [applePurchase(7)];
      server.slow = Completer();
      await open();
      await apple.say([applePurchase(7)]);
      await pumpEventQueue();
      expect(server.sent, ['signed-7']);
      server.slow!.complete();
      await pumpEventQueue();
      expect(apple.finished, [7]);
    });

    test('news with nothing signed is left alone', () async {
      await open();
      await apple.say([applePurchase(0)..receiptData = null]);
      await pumpEventQueue();
      expect(server.sent, isEmpty);
      expect(said, isEmpty);
    });
  });

  group('when the server', () {
    test("can't be reached, it is asked again, each wait longer, and only "
        'then is the purchase finished', () async {
      await open();
      server.answers.addAll([NoticeAnswer.unreached, NoticeAnswer.unreached]);
      await apple.say([applePurchase(7)]);
      await pumpEventQueue();
      expect(server.sent, hasLength(1));
      expect(apple.finished, isEmpty);

      waits.last.$2.complete();
      await pumpEventQueue();
      expect(server.sent, hasLength(2));
      expect(apple.finished, isEmpty);
      expect(said, isEmpty);
      expect(waits.last.$1, waits.first.$1 * 2);

      waits.last.$2.complete();
      await pumpEventQueue();
      expect(server.sent, ['signed-7', 'signed-7', 'signed-7']);
      expect(apple.finished, [7]);
      expect(said, [PlusStoreEvent.turnedOn]);
    });

    test('never answers, the waits stop growing at five minutes', () async {
      await open();
      server.answerTo['signed-7'] = NoticeAnswer.unreached;
      await apple.say([applePurchase(7)]);
      for (var n = 0; n < 12; n++) {
        await pumpEventQueue();
        waits.last.$2.complete();
      }
      expect(waits.last.$1, const Duration(minutes: 5));
      expect(apple.finished, isEmpty);
    });

    test('was out of reach until Rounds closed, the purchase goes again the '
        'next time it opens', () async {
      await open();
      server.answers.add(NoticeAnswer.unreached);
      await apple.say([applePurchase(7)]);
      await pumpEventQueue();
      store.dispose();
      waits.last.$2.complete();
      await pumpEventQueue();
      expect(server.sent, hasLength(1));

      apple.unfinished = [applePurchase(7)];
      final next = StoreKitPlusStore(notices: server, links: links)..start();
      addTearDown(next.dispose);
      await pumpEventQueue();
      expect(server.sent, hasLength(2));
      expect(apple.finished, [7]);
    });

    for (final answer in [NoticeAnswer.refused, NoticeAnswer.notPlaced]) {
      test('says ${answer.name}, it is neither finished, called on, nor '
          'sent over and over', () async {
        await open();
        server.answerTo['signed-7'] = answer;
        await apple.say([applePurchase(7)]);
        await pumpEventQueue();
        expect(server.sent, hasLength(1));
        expect(waits, isEmpty);
        expect(apple.finished, isEmpty);
        expect(said, isEmpty);
      });
    }

    test('only notes a renewal, since its buyer left, it is finished and '
        'turns nothing on', () async {
      await open();
      server.answerTo['signed-7'] = NoticeAnswer.noted;
      await apple.say([applePurchase(7)]);
      await pumpEventQueue();
      expect(apple.finished, [7]);
      expect(said, isEmpty);
    });

    test("has it but Apple can't be told, it still turns on", () async {
      await open();
      apple.finishError = PlatformException(code: 'gone');
      await apple.say([applePurchase(7)]);
      await pumpEventQueue();
      expect(said, [PlusStoreEvent.turnedOn]);
    });
  });

  group('restoring', () {
    test('asks Apple, sends all the account has, and says it once', () async {
      await open();
      apple.owned = [applePurchase(7), applePurchase(8)];
      await store.restore();
      expect(said, [PlusStoreEvent.turnedOn]);
      expect(apple.syncs, 1);
      expect(server.sent, ['signed-7', 'signed-8']);
      expect(apple.finished, [7, 8]);
      await pumpEventQueue();
      expect(said, [PlusStoreEvent.turnedOn]);
    });

    test('finds nothing on an account that has nothing', () async {
      await open();
      await store.restore();
      await pumpEventQueue();
      expect(said, [PlusStoreEvent.nothingToRestore]);
    });

    test('finds nothing when the server kept none of it', () async {
      await open();
      apple.owned = [applePurchase(7), applePurchase(8)];
      server.answers.addAll([NoticeAnswer.noted, NoticeAnswer.notPlaced]);
      await store.restore();
      await pumpEventQueue();
      expect(said, [PlusStoreEvent.nothingToRestore]);
    });

    test("fails, and doesn't say there is nothing, when the server can't be "
        'reached; then goes on trying', () async {
      await open();
      apple.owned = [applePurchase(7)];
      server.answers.addAll([NoticeAnswer.unreached, NoticeAnswer.unreached]);
      await store.restore();
      await pumpEventQueue();
      expect(said, [PlusStoreEvent.failed]);
      waits.last.$2.complete();
      await pumpEventQueue();
      expect(said, [PlusStoreEvent.failed, PlusStoreEvent.turnedOn]);
    });

    test("fails when Apple can't be reached, and closing Apple's sign-in "
        'is a cancel', () async {
      await open();
      apple.syncError = PlatformException(
        code: 'storekit2_failed_to_sync_to_app_store',
        details: 'networkError(offline)',
      );
      await store.restore();
      apple.syncError = PlatformException(
        code: 'storekit2_failed_to_sync_to_app_store',
        details: 'userCancelled',
      );
      await store.restore();
      await pumpEventQueue();
      expect(said, [PlusStoreEvent.failed, PlusStoreEvent.cancelled]);
      expect(server.sent, isEmpty);
    });
  });

  group('Manage', () {
    test("opens Apple's own sheet", () async {
      await store.manage();
      expect(apple.managed, 1);
      expect(links.opened, isEmpty);
    });

    test("opens Apple's page when the sheet can't", () async {
      apple.manageError = PlatformException(
        code: 'storekit2_missing_key_window_scene',
      );
      await store.manage();
      expect(links.opened, [
        Uri.parse('https://apps.apple.com/account/subscriptions'),
      ]);
    });
  });
}
