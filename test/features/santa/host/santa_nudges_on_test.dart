// Whether host setup's Nudge shows (`santaNudgesOnProvider`): only while
// the event is on, as `send_nudge` asks. Not when it is cancelled or its
// day is over, nor before the event has loaded or when it can't.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_provider.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_providers.dart';
import 'package:rounds/features/santa/host/santa_nudges_on.dart';

import '../../../support/fake_clock.dart';
import '../../../support/fake_events_repository.dart';
import '../../../support/fake_time_zone.dart';

const zone = FakeTimeZone.central;

void main() {
  // Sam's swap, Sat, Dec 12 at 7 PM in Central.
  final start = StartsAt(
    zone.momentAt(const CalendarDay(2026, 12, 12), const ClockTime(19, 0)),
  );
  late FakeClock clock;
  late FakeEventsRepository events;

  setUp(() {
    clock = FakeClock(
      zone.momentAt(const CalendarDay(2026, 12, 1), const ClockTime(12, 0)),
    );
    events = FakeEventsRepository(
      caller: () => 'sam',
      groupOf: (_) => 'usuals',
      clock: clock,
      zone: zone,
    );
  });

  ProviderContainer container() {
    final it = ProviderContainer(
      overrides: [
        eventsRepositoryProvider.overrideWithValue(events),
        clockProvider.overrideWithValue(clock),
      ],
    );
    addTearDown(it.dispose);
    return it;
  }

  String swap({bool cancelled = false}) => events.addEvent(
    groupId: 'usuals',
    creatorId: 'sam',
    title: 'Secret Santa swap',
    start: start,
    secretSanta: true,
    cancelled: cancelled,
  );

  Future<bool> nudgesOn(String id) async {
    final read = container();
    final keep = read.listen(santaNudgesOnProvider(id), (_, _) {});
    addTearDown(keep.close);
    expect(keep.read(), isFalse, reason: 'false until the event loads');
    await read.read(eventDetailProvider(id).future);
    return keep.read();
  }

  test('on while the event is on', () async {
    expect(await nudgesOn(swap()), isTrue);
  });

  test('off for a cancelled event', () async {
    expect(await nudgesOn(swap(cancelled: true)), isFalse);
  });

  test('off once its day is over in its zone', () async {
    final id = swap();
    clock.current = zone.momentAt(
      const CalendarDay(2026, 12, 13),
      const ClockTime(0, 0),
    );
    expect(await nudgesOn(id), isFalse);
  });

  test('off when the event can\'t be read', () async {
    final read = container();
    final keep = read.listen(santaNudgesOnProvider('gone'), (_, _) {});
    addTearDown(keep.close);
    await expectLater(
      read.read(eventDetailProvider('gone').future),
      throwsA(anything),
    );
    expect(keep.read(), isFalse);
  });
}
