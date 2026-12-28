// How long one event's chat is kept (photos-2, Part A): a week, or a month
// in a group with Rounds+; a one-off has no group; a lapse keeps the month
// of events over by then; and what it says while the group's limits load
// or can't be read.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/config/group_limits_providers.dart';
import 'package:rounds/core/config/limits_providers.dart';
import 'package:rounds/features/chat/event_chat_days.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/fake_limits_repository.dart';
import '../../support/memory_group_plus.dart';
import 'chat_test_kit.dart';

const EventChatDays _week = (keepDays: 7, warnDays: null);
const EventChatDays _month = (keepDays: 30, warnDays: 3);

void main() {
  final ends = DateTime.utc(2026, 11, 29, 6);
  late FakeGroupLimitsRepository server;
  late ProviderContainer container;

  setUp(() => server = FakeGroupLimitsRepository());

  Future<AsyncValue<EventChatDays>> days({
    String? groupId = 'g1',
    DateTime? endsAt,
    bool remembered = false,
  }) async {
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        authServiceProvider.overrideWithValue(FakeAuth.signedInAs(sam)),
        limitsRepositoryProvider.overrideWithValue(FakeLimitsRepository()),
        groupLimitsRepositoryProvider.overrideWithValue(server),
        groupPlusMemoryProvider.overrideWithValue(
          MemoryGroupPlus({
            if (remembered) MemoryGroupPlus.keyFor(sam.id, 'g1'): true,
          }),
        ),
      ],
    );
    addTearDown(container.dispose);
    final of = (groupId: groupId, endsAt: endsAt ?? ends);
    container.listen(eventChatDaysProvider(of), (_, _) {});
    await pumpEventQueue();
    return container.read(eventChatDaysProvider(of));
  }

  test(
    'a free group\'s chat is kept a week, counting down throughout',
    () async {
      expect((await days()).value, _week);
    },
  );

  test(
    'with Rounds+ it is kept a month, warning for the last three days',
    () async {
      server.limits = fakePlusGroupLimits;
      expect((await days()).value, _month);
    },
  );

  test(
    'a one-off is in no group, so it has the week and asks nothing',
    () async {
      server.limits = fakePlusGroupLimits;
      expect((await days(groupId: null)).value, _week);
      expect(server.reads, isEmpty);
    },
  );

  test('once Rounds+ ended, an event over by then keeps its month and a '
      'later one has the week', () async {
    server.limits = fakeLapsedGroupLimits(
      lockedBefore: ends,
      clearsAt: ends,
      endedAt: ends,
    );
    expect((await days()).value, _month);
    expect(
      (await days(endsAt: ends.add(const Duration(minutes: 1)))).value,
      _week,
    );
  });

  test('buying Rounds+ while the chat is open gives it the month', () async {
    expect((await days()).value, _week);
    server.change('g1', fakePlusGroupLimits);
    await pumpEventQueue();
    expect(
      container
          .read(eventChatDaysProvider((groupId: 'g1', endsAt: ends)))
          .value,
      _month,
    );
  });

  test('while the group\'s limits load it says nothing', () async {
    server.hold = Completer<void>();
    final read = await days();
    expect(read.isLoading, isTrue);
    expect(read.hasValue, isFalse);
    server.hold!.complete();
  });

  test('when they can\'t be read it says the week, but never of a group the '
      'phone remembers with Rounds+', () async {
    server.error = Exception('offline');
    expect((await days()).value, _week);
    final remembered = await days(remembered: true);
    expect(remembered.hasValue, isFalse);
    expect(remembered.hasError, isTrue);
  });
}
