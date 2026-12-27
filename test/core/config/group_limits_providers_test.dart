// The phone's one place to ask what a group has (limits-1, Part G): read
// once and kept, read again quietly, remembered for the next open, and
// never one person's answer for another.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/group_limits.dart';
import 'package:rounds/core/config/group_limits_providers.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/memory_group_plus.dart';

const g1 = 'g1';

final sam = testPeople[0];
final jordan = testPeople[1];

/// The providers on fakes, with [limits] and [has] of [g1] listened to as
/// a screen would, every value in order.
class Phone {
  Phone({FakeAuth? auth, Map<String, bool>? remembered})
    : auth = auth ?? FakeAuth.signedInAs(sam),
      memory = MemoryGroupPlus(remembered) {
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(this.auth),
        groupLimitsRepositoryProvider.overrideWithValue(server),
        groupPlusMemoryProvider.overrideWithValue(memory),
      ],
    );
    addTearDown(container.dispose);
  }

  final FakeAuth auth;
  final server = FakeGroupLimitsRepository();
  final MemoryGroupPlus memory;
  late final ProviderContainer container;

  final limits = <AsyncValue<GroupLimits>>[];
  final has = <AsyncValue<bool>>[];

  void watchLimits() => container.listen(
    groupLimitsProvider(g1),
    (_, next) => limits.add(next),
    fireImmediately: true,
  );

  void watchHas() => container.listen(
    groupHasPlusProvider(g1),
    (_, next) => has.add(next),
    fireImmediately: true,
  );

  /// What a screen shows: the free look until it knows.
  bool get shown => container.read(groupHasPlusProvider(g1)).value ?? false;

  AsyncValue<GroupLimits> get read => container.read(groupLimitsProvider(g1));

  /// Waits for the signed-in person's first read to land or fail.
  Future<GroupLimits> firstRead([String groupId = g1]) => container.read(
    groupLimitsOfProvider((
      personId: auth.current!.id,
      groupId: groupId,
    )).future,
  );

  Future<void> readAgain() => container
      .read(
        groupLimitsOfProvider((
          personId: auth.current!.id,
          groupId: g1,
        )).notifier,
      )
      .readAgain();
}

void main() {
  group('a group\'s limits', () {
    test('are read from the server once, and kept', () async {
      final phone = Phone()..watchLimits();

      expect(await phone.firstRead(), fakeFreeGroupLimits);
      await phone.firstRead();
      expect(phone.server.reads, [g1]);
    });

    test('are each group\'s own', () async {
      final phone = Phone();
      phone.server.byGroup['g2'] = fakePlusGroupLimits;

      phone.watchLimits();
      final first = await phone.firstRead();
      phone.container.listen(groupLimitsProvider('g2'), (_, _) {});
      final second = await phone.firstRead('g2');

      expect(first.hasPlus, isFalse);
      expect(second.hasPlus, isTrue);
      expect(phone.server.reads, [g1, 'g2']);
    });

    test('when they can\'t be read there is no value, and it isn\'t tried '
        'again by itself', () async {
      final phone = Phone()..watchLimits();
      phone.server.error = Exception('offline');

      await expectLater(phone.firstRead(), throwsException);
      expect(phone.read.value, isNull);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(phone.server.reads, [g1]);
    });

    test('a read that failed is put right by reading again', () async {
      final phone = Phone()..watchLimits();
      phone.server.error = Exception('offline');
      await expectLater(phone.firstRead(), throwsException);

      phone.server.error = null;
      await phone.readAgain();

      expect(phone.read.value, fakeFreeGroupLimits);
    });

    test('reading again is quiet: what shows stays until the new answer '
        'lands', () async {
      final phone = Phone()..watchLimits();
      await phone.firstRead();
      await pumpEventQueue();
      phone.limits.clear();

      phone.server
        ..byGroup[g1] = fakePlusGroupLimits
        ..hold = Completer<void>();
      final reading = phone.readAgain();
      await pumpEventQueue();
      expect(phone.limits, isEmpty);
      expect(phone.read, const AsyncData(fakeFreeGroupLimits));

      phone.server.hold!.complete();
      await reading;
      await pumpEventQueue();
      expect(phone.limits, [const AsyncData(fakePlusGroupLimits)]);
    });

    test('reading again offline keeps what was last read', () async {
      final phone = Phone()..watchLimits();
      phone.server.byGroup[g1] = fakePlusGroupLimits;
      await phone.firstRead();
      await pumpEventQueue();
      phone.limits.clear();

      phone.server.error = Exception('offline');
      await phone.readAgain();
      await pumpEventQueue();

      expect(phone.limits, isEmpty);
      expect(phone.read.value, fakePlusGroupLimits);
    });

    test('however many ask while a read is on its way, one more follows '
        'it, and what lands is the latest', () async {
      final phone = Phone()..watchLimits();
      await phone.firstRead();
      phone.server.reads.clear();

      final hold = phone.server.hold = Completer<void>();
      final first = phone.readAgain();
      await pumpEventQueue();
      unawaited(phone.readAgain());
      unawaited(phone.readAgain());
      unawaited(phone.readAgain());
      phone.server
        ..byGroup[g1] = fakePlusGroupLimits
        ..hold = null;
      hold.complete();
      await first;

      expect(phone.server.reads, [g1, g1]);
      expect(phone.read.value, fakePlusGroupLimits);
    });

    test(
      'with nobody signed in there are none, and nothing is asked',
      () async {
        final phone = Phone(auth: FakeAuth.signedOut())..watchLimits();
        phone.container.listen(liveGroupLimitsProvider(g1), (_, _) {});
        await pumpEventQueue();

        expect(phone.read.value, isNull);
        expect(phone.server.reads, isEmpty);
        expect(phone.server.listening, 0);
      },
    );
  });

  group('whether a group has Rounds+', () {
    test('is kept on the phone each time the server answers', () async {
      final phone = Phone()..watchLimits();
      phone.server.byGroup[g1] = fakePlusGroupLimits;
      await phone.firstRead();
      await pumpEventQueue();
      expect(phone.memory.kept, {MemoryGroupPlus.keyFor(sam.id, g1): true});

      phone.server.byGroup[g1] = fakeFreeGroupLimits;
      await phone.readAgain();
      await pumpEventQueue();
      expect(phone.memory.kept, {MemoryGroupPlus.keyFor(sam.id, g1): false});
    });

    test('a phone that can\'t keep it still gets its limits', () async {
      final phone = Phone()..watchLimits();
      phone.memory.failure = Exception('disk full');

      expect(await phone.firstRead(), fakeFreeGroupLimits);
      await pumpEventQueue();
    });

    test('is there at once from what the phone remembers, before the '
        'server answers', () async {
      final phone = Phone(
        remembered: {MemoryGroupPlus.keyFor(sam.id, g1): true},
      );
      phone.server
        ..byGroup[g1] = fakePlusGroupLimits
        ..hold = Completer<void>();
      phone.watchHas();
      expect(phone.shown, isFalse);

      await pumpEventQueue();

      expect(phone.shown, isTrue);
      // The server agreeing is no change: nothing to pop in.
      phone.server.hold!.complete();
      await pumpEventQueue();
      expect(phone.has.whereType<AsyncData<bool>>(), [
        const AsyncData<bool>(true),
      ]);
    });

    test('the server\'s answer replaces what was remembered', () async {
      final phone = Phone(
        remembered: {MemoryGroupPlus.keyFor(sam.id, g1): true},
      );
      phone.server.hold = Completer<void>();
      phone.watchHas();
      await pumpEventQueue();
      expect(phone.shown, isTrue);

      phone.server.hold!.complete();
      await pumpEventQueue();

      expect(phone.shown, isFalse);
      expect(phone.memory.kept, {MemoryGroupPlus.keyFor(sam.id, g1): false});
    });

    test('a phone that remembers nothing shows the free look until the '
        'server answers', () async {
      final phone = Phone();
      phone.server
        ..byGroup[g1] = fakePlusGroupLimits
        ..hold = Completer<void>();
      phone.watchHas();
      await pumpEventQueue();
      expect(phone.shown, isFalse);
      expect(phone.container.read(groupHasPlusProvider(g1)).isLoading, isTrue);

      phone.server.hold!.complete();
      await pumpEventQueue();

      expect(phone.shown, isTrue);
      // Its first answer is a yes: no change from a no, so nothing pops.
      expect(phone.has.whereType<AsyncData<bool>>(), [
        const AsyncData<bool>(true),
      ]);
    });

    test('goes from a no to a yes when Rounds+ starts, and back when it '
        'ends', () async {
      final phone = Phone()
        ..watchLimits()
        ..watchHas();
      await pumpEventQueue();
      expect(phone.has.last, const AsyncData<bool>(false));

      phone.server.byGroup[g1] = fakePlusGroupLimits;
      await phone.readAgain();
      await pumpEventQueue();
      expect(phone.has.last, const AsyncData<bool>(true));

      phone.server.byGroup[g1] = fakeFreeGroupLimits;
      await phone.readAgain();
      await pumpEventQueue();
      expect(phone.has.whereType<AsyncData<bool>>(), [
        const AsyncData<bool>(false),
        const AsyncData<bool>(true),
        const AsyncData<bool>(false),
      ]);
    });

    test('offline, a phone that remembers keeps its answer, and one that '
        'doesn\'t shows the free look', () async {
      final remembers = Phone(
        remembered: {MemoryGroupPlus.keyFor(sam.id, g1): true},
      );
      remembers.server.error = Exception('offline');
      remembers.watchHas();
      await pumpEventQueue();
      expect(remembers.shown, isTrue);

      final blank = Phone();
      blank.server.error = Exception('offline');
      blank.watchHas();
      await pumpEventQueue();
      expect(blank.shown, isFalse);
      expect(blank.container.read(groupHasPlusProvider(g1)).hasError, isTrue);
    });

    test(
      'a phone that can\'t read what it remembers asks the server',
      () async {
        final phone = Phone();
        phone.memory.failure = Exception('unreadable');
        phone.server.byGroup[g1] = fakePlusGroupLimits;
        phone.watchHas();
        await pumpEventQueue();
        expect(phone.shown, isTrue);
      },
    );

    test('with nobody signed in it is a no, and nothing is asked', () async {
      final phone = Phone(auth: FakeAuth.signedOut())..watchHas();
      await pumpEventQueue();

      expect(phone.has.last, const AsyncData<bool>(false));
      expect(phone.server.reads, isEmpty);
    });
  });

  group('when someone else signs in', () {
    test('what was kept for the person before is forgotten, and the limits '
        'are read afresh', () async {
      final phone = Phone()
        ..watchLimits()
        ..watchHas();
      phone.server.byGroup[g1] = fakePlusGroupLimits;
      await pumpEventQueue();
      expect(phone.shown, isTrue);
      expect(phone.server.reads, [g1]);

      // Jordan isn't in a group with Rounds+.
      phone.server
        ..byGroup[g1] = fakeFreeGroupLimits
        ..hold = Completer<void>();
      phone.auth.emit(jordan);
      await pumpEventQueue();

      // Sam's yes never shows for Jordan, even before the server answers.
      expect(phone.memory.forgotten, [sam.id]);
      expect(phone.read.value, isNull);
      expect(phone.shown, isFalse);

      phone.server.hold!.complete();
      await pumpEventQueue();
      expect(phone.server.reads, [g1, g1]);
      expect(phone.read.value, fakeFreeGroupLimits);
      expect(phone.shown, isFalse);
      expect(phone.memory.kept, {MemoryGroupPlus.keyFor(jordan.id, g1): false});
    });

    test('signing out forgets, and leaves a no', () async {
      final phone = Phone()
        ..watchLimits()
        ..watchHas();
      phone.server.byGroup[g1] = fakePlusGroupLimits;
      await pumpEventQueue();
      expect(phone.shown, isTrue);

      phone.auth.emit(null);
      await pumpEventQueue();

      expect(phone.memory.forgotten, [sam.id]);
      expect(phone.memory.kept, isEmpty);
      expect(phone.shown, isFalse);
      expect(phone.read.value, isNull);
      expect(phone.server.reads, [g1]);
    });
  });

  group('while a screen that uses them shows', () {
    test('the limits are read again when it opens, and each time a pass '
        'changes', () async {
      final phone = Phone()..watchLimits();
      await phone.firstRead();
      phone.server
        ..joins = false
        ..reads.clear();

      final shown = phone.container.listen(
        liveGroupLimitsProvider(g1),
        (_, _) {},
      );
      await pumpEventQueue();
      expect(phone.server.reads, [g1]);
      expect(phone.server.listening, 1);

      phone.server.change(g1, fakePlusGroupLimits);
      await pumpEventQueue();
      expect(phone.server.reads, [g1, g1]);
      expect(phone.read.value, fakePlusGroupLimits);

      // Covered, or Rounds in the background: it lets go.
      shown.close();
      await phone.container.pump();
      expect(phone.server.listening, 0);
      phone.server.change(g1, fakeFreeGroupLimits);
      await pumpEventQueue();
      expect(phone.server.reads, [g1, g1]);

      // Back in front: read again, since a pass that ran out sent nothing.
      phone.container.listen(liveGroupLimitsProvider(g1), (_, _) {});
      await pumpEventQueue();
      expect(phone.server.reads, [g1, g1, g1]);
      expect(phone.read.value, fakeFreeGroupLimits);
    });

    test('joining the live changes, or joining again after a lost '
        'connection, reads once more', () async {
      final phone = Phone()..watchLimits();
      await phone.firstRead();
      phone.server.reads.clear();

      phone.container.listen(liveGroupLimitsProvider(g1), (_, _) {});
      await pumpEventQueue();

      // The open's read, and the join's following it.
      expect(phone.server.reads, [g1, g1]);
    });

    test(
      'it opens on limits never read before without asking twice over',
      () async {
        final phone = Phone();
        phone.server
          ..joins = false
          ..hold = Completer<void>();
        phone
          ..watchLimits()
          ..container.listen(liveGroupLimitsProvider(g1), (_, _) {});
        await pumpEventQueue();
        phone.server.hold!.complete();
        await pumpEventQueue();

        expect(phone.read.value, fakeFreeGroupLimits);
        expect(phone.server.reads, [g1]);
      },
    );
  });
}
