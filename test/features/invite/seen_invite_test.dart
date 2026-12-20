// The seen invite (Sprint 13, decision 16): the last live invite link
// opened on this phone fills in Join or start's code field, for someone who
// opened a link but signed up another way instead of tapping Join.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/session_lapse.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/setup/setup_stage.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/invite/invite_preview.dart';
import 'package:rounds/features/invite/pending_invite_store.dart';
import 'package:rounds/features/invite/seen_invite.dart';
import 'package:rounds/features/join/join_or_start_screen.dart';

import '../../support/memory_invite_store.dart';
import '../join/join_or_start_test_world.dart' hide taylor;
import '../join/join_or_start_test_world.dart' as join show taylor;
import 'invite_link_kit.dart';

/// A phone that won't keep anything.
class RefusingStore implements PendingInviteStore {
  @override
  Future<String?> read() async => throw Exception('no preferences');

  @override
  Future<void> write(String code) async => throw Exception('no preferences');

  @override
  Future<void> clear() async => throw Exception('no preferences');
}

/// The setup stage, moved by hand.
class HeldStage extends Notifier<SetupStage> {
  @override
  SetupStage build() => SetupStage.signedOut;

  void put(SetupStage value) => state = value;
}

final heldStage = NotifierProvider<HeldStage, SetupStage>(HeldStage.new);

/// Where the session stands, moved by hand.
class HeldSession extends Notifier<SessionState> {
  @override
  SessionState build() => SessionState.signedOut;

  void put(SessionState value) => state = value;
}

final heldSession = NotifierProvider<HeldSession, SessionState>(
  HeldSession.new,
);

ProviderContainer containerWith(PendingInviteStore store, {String? atStart}) {
  final container = ProviderContainer(
    overrides: [
      seenInviteStoreProvider.overrideWithValue(store),
      seenInviteAtStartProvider.overrideWithValue(atStart),
      setupStageProvider.overrideWith((ref) => ref.watch(heldStage)),
      sessionStateProvider.overrideWith((ref) => ref.watch(heldSession)),
    ],
  );
  addTearDown(container.dispose);
  container.listen(seenInviteProvider, (_, _) {});
  return container;
}

void main() {
  group('the seen invite', () {
    test('starts with the code the phone had when the app started', () {
      final container = containerWith(MemoryInviteStore(), atStart: 'K7Q2XM');
      expect(container.read(seenInviteProvider), 'K7Q2XM');
    });

    test('remember keeps it on the phone, and forget clears it', () async {
      final store = MemoryInviteStore();
      final container = containerWith(store);
      await container.read(seenInviteProvider.notifier).remember('K7Q2XM');
      expect(container.read(seenInviteProvider), 'K7Q2XM');
      expect(store.code, 'K7Q2XM');

      await container.read(seenInviteProvider.notifier).forget();
      expect(container.read(seenInviteProvider), isNull);
      expect(store.code, isNull);
    });

    test('getting into a group forgets it', () async {
      final store = MemoryInviteStore('K7Q2XM');
      final container = containerWith(store, atStart: 'K7Q2XM');
      container.read(heldStage.notifier).put(SetupStage.ready);
      await pumpEventQueue();
      expect(container.read(seenInviteProvider), isNull);
      expect(store.code, isNull);
    });

    test('opened while nobody is signed in, it is still there once they '
        'sign up (decision 16)', () async {
      final store = MemoryInviteStore();
      final container = containerWith(store);
      await container.read(seenInviteProvider.notifier).remember('K7Q2XM');

      container.read(heldSession.notifier).put(SessionState.signedIn);
      container.read(heldStage.notifier).put(SetupStage.needsGroup);
      await pumpEventQueue();
      expect(container.read(seenInviteProvider), 'K7Q2XM');
      expect(store.code, 'K7Q2XM');
    });

    for (final after in [SessionState.signedOut, SessionState.lapsed]) {
      test(
        'opened by someone signed in, it goes once they are '
        '${after.name}: the next person on the phone didn\'t open it',
        () async {
          final store = MemoryInviteStore();
          final container = containerWith(store);
          container.read(heldSession.notifier).put(SessionState.signedIn);
          container.read(heldStage.notifier).put(SetupStage.ready);
          await pumpEventQueue();
          // Someone in a group opened a link and didn't join.
          await container.read(seenInviteProvider.notifier).remember('K7Q2XM');

          container.read(heldSession.notifier).put(after);
          container.read(heldStage.notifier).put(SetupStage.signedOut);
          await pumpEventQueue();
          expect(container.read(seenInviteProvider), isNull);
          expect(store.code, isNull);
        },
      );
    }

    test('a phone that won\'t keep it still has it for this run', () async {
      final container = containerWith(RefusingStore());
      await container.read(seenInviteProvider.notifier).remember('K7Q2XM');
      expect(container.read(seenInviteProvider), 'K7Q2XM');
    });
  });

  group('an invite link', () {
    testWidgets('showing a live invite remembers its code', (tester) async {
      final world = InviteWorld();
      await pumpInvite(tester, world);
      expect(world.seen.code, code);
    });

    testWidgets('showing it expired forgets the code it remembered', (
      tester,
    ) async {
      final world = InviteWorld(
        preview: const InviteExpired(inviterName: 'Sam'),
      );
      world.seen.code = code;
      await pumpInvite(tester, world);
      expect(world.seen.code, isNull);
    });
  });

  group('Join or start a group', () {
    testWidgets('starts with the seen code typed in, and joins with it', (
      tester,
    ) async {
      final world = await openJoin(tester, seenInvite: liveCode);
      expect(
        find.descendant(of: codeField, matching: find.text(liveCode)),
        findsOneWidget,
      );
      await tester.tap(mainButton);
      await tester.pumpAndSettle();
      expect(find.byType(JoinOrStartScreen), findsNothing);
      expect(world.crew.groupOf(join.taylor.id), world.samsGroup);
    });

    testWidgets('with none seen, the code field starts empty', (tester) async {
      await openJoin(tester);
      expect(
        find.descendant(of: codeField, matching: find.text(liveCode)),
        findsNothing,
      );
      expect(onJoin(AppTextField), findsNWidgets(2));
    });
  });
}
