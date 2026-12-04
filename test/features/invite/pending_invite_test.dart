// The pending invite (Sprint 13): kept on the phone, read before the app
// starts, and forgotten once the person is set up or signs out.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/session_lapse.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/setup/setup_stage.dart';
import 'package:rounds/features/invite/pending_invite.dart';
import 'package:rounds/features/invite/pending_invite_store.dart';
import 'package:rounds/features/invite/prefs_pending_invite_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MemoryStore implements PendingInviteStore {
  String? code;

  @override
  Future<String?> read() async => code;

  @override
  Future<void> write(String code) async => this.code = code;

  @override
  Future<void> clear() async => code = null;
}

/// A value a test moves by hand, standing in for the stage and session.
class Held<T> extends Notifier<T> {
  Held(this.first);

  final T first;

  @override
  T build() => first;

  void put(T value) => state = value;
}

final stage = NotifierProvider<Held<SetupStage>, SetupStage>(
  () => Held(SetupStage.signedOut),
);
final session = NotifierProvider<Held<SessionState>, SessionState>(
  () => Held(SessionState.signedOut),
);

ProviderContainer containerWith(MemoryStore store, {String? atStart}) {
  final container = ProviderContainer(
    overrides: [
      pendingInviteStoreProvider.overrideWithValue(store),
      pendingInviteAtStartProvider.overrideWithValue(atStart),
      setupStageProvider.overrideWith((ref) => ref.watch(stage)),
      sessionStateProvider.overrideWith((ref) => ref.watch(session)),
    ],
  );
  addTearDown(container.dispose);
  // Kept alive, as the router keeps it.
  container.listen(pendingInviteProvider, (_, _) {});
  return container;
}

void main() {
  test('starts with what the phone had when the app started', () {
    final container = containerWith(MemoryStore(), atStart: 'K7M2QX');
    expect(container.read(pendingInviteProvider), 'K7M2QX');
  });

  test('set keeps the code on the phone, and clear forgets it', () async {
    final store = MemoryStore();
    final container = containerWith(store);
    expect(container.read(pendingInviteProvider), isNull);

    await container.read(pendingInviteProvider.notifier).set('K7M2QX');
    expect(container.read(pendingInviteProvider), 'K7M2QX');
    expect(store.code, 'K7M2QX');

    await container.read(pendingInviteProvider.notifier).clear();
    expect(container.read(pendingInviteProvider), isNull);
    expect(store.code, isNull);
  });

  test('set while signed out survives signing in, and goes once the person '
      'is in a group', () async {
    final store = MemoryStore();
    final container = containerWith(store);
    await container.read(pendingInviteProvider.notifier).set('K7M2QX');

    container.read(session.notifier).put(SessionState.signedIn);
    for (final next in [
      SetupStage.checking,
      SetupStage.needsProfile,
      SetupStage.needsGroup,
    ]) {
      container.read(stage.notifier).put(next);
      await pumpEventQueue();
      expect(container.read(pendingInviteProvider), 'K7M2QX', reason: '$next');
    }

    container.read(stage.notifier).put(SetupStage.ready);
    await pumpEventQueue();
    expect(container.read(pendingInviteProvider), isNull);
    expect(store.code, isNull);
  });

  for (final after in [SessionState.signedOut, SessionState.lapsed]) {
    test('signing in, then ${after.name}, forgets it', () async {
      final store = MemoryStore();
      final container = containerWith(store);
      container.read(session.notifier).put(SessionState.signedIn);
      await pumpEventQueue();
      await container.read(pendingInviteProvider.notifier).set('K7M2QX');

      container.read(session.notifier).put(after);
      await pumpEventQueue();
      expect(container.read(pendingInviteProvider), isNull);
      expect(store.code, isNull);
    });
  }

  group('PrefsPendingInviteStore', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('keeps one code until cleared', () async {
      const store = PrefsPendingInviteStore();
      expect(await store.read(), isNull);
      await store.write('K7M2QX');
      expect(await store.read(), 'K7M2QX');
      await store.write('ABCDEF');
      expect(await store.read(), 'ABCDEF');
      await store.clear();
      expect(await store.read(), isNull);
    });
  });
}
