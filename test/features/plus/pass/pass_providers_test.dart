// The phone's one place to ask about a group's pass: read once and kept,
// and read again quietly whenever the group's limits are.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/group_limits_providers.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/plus/pass/pass_failure.dart';
import 'package:rounds/features/plus/pass/pass_providers.dart';

import '../../../support/fake_auth.dart';
import '../../../support/fake_group_limits_repository.dart';
import '../../../support/fake_pass_repository.dart';
import '../../../support/memory_group_plus.dart';

const _on = GroupPass(state: PassState.active, plan: PassPlan.yearly);

class _Phone {
  _Phone({FakeAuth? auth}) {
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(
          auth ?? FakeAuth.signedInAs(testPeople.first),
        ),
        groupLimitsRepositoryProvider.overrideWithValue(limits),
        groupPlusMemoryProvider.overrideWithValue(MemoryGroupPlus()),
        passRepositoryProvider.overrideWithValue(passes),
      ],
    );
    addTearDown(container.dispose);
    container.listen(
      groupPassProvider('g1'),
      (_, next) => seen.add(next),
      fireImmediately: true,
    );
  }

  final limits = FakeGroupLimitsRepository();
  final passes = FakePassRepository();
  late final ProviderContainer container;
  final seen = <AsyncValue<GroupPass>>[];

  GroupPass? get value => container.read(groupPassProvider('g1')).value;

  /// A screen that uses the pass comes into view, until it is closed.
  ProviderSubscription<void> show() =>
      container.listen(liveGroupPassProvider('g1'), (_, _) {});
}

void main() {
  test('it is read once, and kept', () async {
    final phone = _Phone();
    phone.passes.byGroup['g1'] = _on;
    await pumpEventQueue();
    expect(phone.value, _on);
    phone.container.read(groupPassProvider('g1'));
    await pumpEventQueue();
    expect(phone.passes.reads, ['g1']);
  });

  test('a screen showing again reads it again, quietly, and the limits with '
      'it', () async {
    final phone = _Phone();
    phone.limits.joins = false;
    await pumpEventQueue();
    phone
      ..seen.clear()
      ..passes.byGroup['g1'] = _on;
    phone.limits.reads.clear();

    final screen = phone.show();
    await pumpEventQueue();
    expect(phone.seen, [const AsyncData(_on)], reason: 'no loading between');
    expect(phone.limits.reads, isNotEmpty);

    screen.close();
    await pumpEventQueue();
    phone.passes.reads.clear();
    phone.show();
    await pumpEventQueue();
    expect(phone.passes.reads, ['g1']);
  });

  test(
    'a pass changing live is read at once, only while a screen shows',
    () async {
      final phone = _Phone();
      phone.limits.joins = false;
      final screen = phone.show();
      await pumpEventQueue();
      phone.passes
        ..reads.clear()
        ..byGroup['g1'] = _on;
      phone.limits.passChanged();
      await pumpEventQueue();
      expect(phone.passes.reads, ['g1']);
      expect(phone.value, _on);

      screen.close();
      await pumpEventQueue();
      phone.limits.passChanged();
      await pumpEventQueue();
      expect(phone.passes.reads, ['g1']);
      expect(phone.limits.listening, 0);
    },
  );

  test('changes that land while it reads are one more read, and the last '
      'answer wins', () async {
    final phone = _Phone();
    phone.limits.joins = false;
    phone.show();
    await pumpEventQueue();
    phone.passes.reads.clear();

    final hold = phone.passes.hold = Completer<void>();
    phone.limits
      ..passChanged()
      ..passChanged()
      ..passChanged();
    await pumpEventQueue();
    phone.passes
      ..byGroup['g1'] = _on
      ..hold = null;
    hold.complete();
    await pumpEventQueue();
    expect(phone.passes.reads, ['g1', 'g1']);
    expect(phone.value, _on);
  });

  test('offline, what was read stays; never read, it has no value until it '
      'can be', () async {
    final phone = _Phone();
    phone.limits.joins = false;
    phone.passes.failure = const PassFailure(PassFailureKind.offline);
    phone.show();
    await pumpEventQueue();
    expect(phone.value, isNull);

    phone.passes
      ..failure = null
      ..byGroup['g1'] = _on;
    phone.limits.passChanged();
    await pumpEventQueue();
    expect(phone.value, _on);

    phone.passes.failure = const PassFailure(PassFailureKind.offline);
    phone.limits.passChanged();
    await pumpEventQueue();
    expect(phone.value, _on);
    expect(phone.seen.last.hasError, isFalse);
  });

  test('with nobody signed in nothing is asked', () async {
    final phone = _Phone(auth: FakeAuth.signedOut())..show();
    await pumpEventQueue();
    expect(phone.value, isNull);
    expect(phone.passes.reads, isEmpty);
    expect(phone.limits.listening, 0);
  });
}
