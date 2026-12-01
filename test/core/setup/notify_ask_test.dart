// Where Allow notifications stands on this phone, for the router: shown
// when never answered and the phone's permission is still askable; not
// shown, and not recorded as answered, when pushes are already allowed or
// blocked; and never in anyone's way when the phone can't say.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/pushes/notify_ask_store.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/core/pushes/push_providers.dart';
import 'package:rounds/core/setup/notify_ask.dart';

import '../../support/fake_pushes.dart';

/// A phone whose preferences can't be read or written.
class BrokenStore implements NotifyAskStore {
  @override
  Future<bool> asked() => Future.error(StateError('no preferences'));

  @override
  Future<void> markAsked() => Future.error(StateError('no preferences'));
}

ProviderContainer phone({
  NotifyAskStore? store,
  PushPermissionState permission = PushPermissionState.askable,
}) {
  final container = ProviderContainer(
    overrides: [
      notifyAskStoreProvider.overrideWithValue(store ?? FakeNotifyAskStore()),
      pushPermissionProvider.overrideWithValue(
        FakePushPermission(state: permission),
      ),
    ],
  );
  addTearDown(container.dispose);
  container.listen(notifyAskProvider, (_, _) {});
  return container;
}

Future<NotifyAsk> settle(ProviderContainer container) async {
  await container.read(notifyAskGateProvider.future).catchError((_) => false);
  return container.read(notifyAskProvider);
}

void main() {
  test('unknown while it is found out', () {
    final container = phone(store: FakeNotifyAskStore(wasAsked: false));
    expect(container.read(notifyAskProvider), NotifyAsk.unknown);
  });

  test('pending when never answered and the prompt can still show', () async {
    final container = phone(store: FakeNotifyAskStore(wasAsked: false));
    expect(await settle(container), NotifyAsk.pending);
  });

  test('settled once answered, whatever the permission', () async {
    for (final permission in PushPermissionState.values) {
      final container = phone(
        store: FakeNotifyAskStore(),
        permission: permission,
      );
      expect(await settle(container), NotifyAsk.settled, reason: '$permission');
    }
  });

  test('settled, and not recorded, when pushes are already allowed or '
      'blocked', () async {
    for (final permission in [
      PushPermissionState.allowed,
      PushPermissionState.blocked,
    ]) {
      final store = FakeNotifyAskStore(wasAsked: false);
      final container = phone(store: store, permission: permission);
      expect(await settle(container), NotifyAsk.settled, reason: '$permission');
      expect(store.marks, 0);
      expect(store.wasAsked, isFalse);
    }
  });

  test('answering records it and settles it', () async {
    final store = FakeNotifyAskStore(wasAsked: false);
    final container = phone(store: store);
    expect(await settle(container), NotifyAsk.pending);

    await container.read(notifyAskGateProvider.notifier).answered();
    expect(container.read(notifyAskProvider), NotifyAsk.settled);
    expect(store.marks, 1);
  });

  test(
    "a phone that can't read its preferences is never stopped by it",
    () async {
      final container = phone(store: BrokenStore());
      expect(await settle(container), NotifyAsk.settled);
    },
  );

  test("a phone that can't keep the answer still goes on to Home", () async {
    final store = FakeNotifyAskStore(wasAsked: false);
    final container = ProviderContainer(
      overrides: [
        notifyAskStoreProvider.overrideWithValue(store),
        pushPermissionProvider.overrideWithValue(FakePushPermission()),
      ],
    );
    addTearDown(container.dispose);
    container.listen(notifyAskProvider, (_, _) {});
    expect(await settle(container), NotifyAsk.pending);

    container.updateOverrides([
      notifyAskStoreProvider.overrideWithValue(BrokenStore()),
      pushPermissionProvider.overrideWithValue(FakePushPermission()),
    ]);
    await container.read(notifyAskGateProvider.notifier).answered();
    expect(container.read(notifyAskProvider), NotifyAsk.settled);
  });
}
