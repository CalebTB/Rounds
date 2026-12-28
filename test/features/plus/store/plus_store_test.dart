// Which store a phone gets, and what the stand-in for Apple's does. That a
// release build can't reach the stand-in is scripts/check_release_guards.py's
// to say, and scripts/selftest.py proves that check.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/group_limits_providers.dart';
import 'package:rounds/core/config/plus_buy_open.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/plus/pass/pass_failure.dart';
import 'package:rounds/features/plus/pass/pass_providers.dart';
import 'package:rounds/features/plus/store/no_plus_store.dart';
import 'package:rounds/features/plus/store/plus_store.dart';
import 'package:rounds/features/plus/store/plus_store_event.dart';
import 'package:rounds/features/plus/store/plus_store_providers.dart';
import 'package:rounds/features/plus/store/stand_in_plus_store.dart';

import '../../../support/fake_auth.dart';
import '../../../support/fake_group_limits_repository.dart';
import '../../../support/fake_pass_repository.dart';
import '../../../support/memory_group_plus.dart';

void main() {
  late FakePassRepository passes;
  late ProviderContainer container;

  setUp(() {
    passes = FakePassRepository();
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(
          FakeAuth.signedInAs(testPeople.first),
        ),
        groupLimitsRepositoryProvider.overrideWithValue(
          FakeGroupLimitsRepository(),
        ),
        groupPlusMemoryProvider.overrideWithValue(MemoryGroupPlus()),
        passRepositoryProvider.overrideWithValue(passes),
      ],
    );
    addTearDown(container.dispose);
  });

  PlusStore storeOn(TargetPlatform phone) {
    debugDefaultTargetPlatformOverride = phone;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    return container.read(plusStoreProvider);
  }

  test('a debug build on an iPhone gets the stand-in', () {
    expect(storeOn(TargetPlatform.iOS), isA<StandInPlusStore>());
  });

  test('Android sells nothing', () async {
    final store = storeOn(TargetPlatform.android);
    expect(store, isA<NoPlusStore>());
    expect(store.canBuy, isFalse);
    expect(await store.products('y', 'm'), (yearly: null, monthly: null));
    expect(await store.events.isEmpty, isTrue);
  });

  group('the stand-in', () {
    late PlusStore store;
    late List<PlusStoreEvent> said;

    setUp(() {
      store = storeOn(TargetPlatform.iOS);
      said = [];
      store.events.listen(said.add);
    });

    test('has the two real prices, under the ids it is asked for', () async {
      final (:yearly, :monthly) = await store.products('y', 'm');
      expect(
        (yearly!.id, yearly.price, yearly.amount),
        ('y', r'$24.99', 24.99),
      );
      expect(
        (monthly!.id, monthly.price, monthly.amount),
        ('m', r'$2.99', 2.99),
      );
      expect(store.canBuy, isTrue);
    });

    test(
      'buys by giving the group whose Buy screen is open a test pass',
      () async {
        container.read(plusBuyOpenProvider.notifier).opened('g1');
        await store.buy('y', 'token');
        await pumpEventQueue();
        expect(passes.testPasses, [(groupId: 'g1', state: PassState.active)]);
        expect(said, [PlusStoreEvent.turnedOn]);
      },
    );

    test('fails where the server takes no test passes', () async {
      passes.failure = const PassFailure(PassFailureKind.testOff);
      container.read(plusBuyOpenProvider.notifier).opened('g1');
      await store.buy('y', 'token');
      await pumpEventQueue();
      expect(said, [PlusStoreEvent.failed]);
    });

    test('fails, and gives nobody a pass, with no Buy screen open', () async {
      await store.buy('y', 'token');
      await pumpEventQueue();
      expect(passes.testPasses, isEmpty);
      expect(said, [PlusStoreEvent.failed]);
    });

    test('never finds anything to restore', () async {
      await store.restore();
      await pumpEventQueue();
      expect(said, [PlusStoreEvent.nothingToRestore]);
    });
  });
}
