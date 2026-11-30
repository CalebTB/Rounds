// The form's state on its own: what it sends, to which group, and with
// which id.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/event_form/event_form.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_failure.dart';

import '../../support/fake_id_maker.dart';
import '../../support/fake_time_zone.dart';
import 'event_form_support.dart';

/// A Create form for [world]'s group, or none, filled in and ready to
/// send, its ids from [ids].
EventForm readyToSend(FormWorld world, FakeIdMaker ids, {bool group = true}) {
  final form = EventForm(
    target: NewEventIn(group ? world.groupId : null),
    events: world.events,
    zone: () => FakeTimeZone.central,
    zoneName: () async => 'America/Chicago',
    ids: ids,
  );
  addTearDown(form.dispose);
  form.title.text = 'Friendsgiving';
  form.pickDay(const CalendarDay(2026, 12, 12));
  return form;
}

/// Puts an event of Jordan's in the group with [id], as another phone that
/// drew the same id would have.
void jordansEventHas(FormWorld world, String id) => world.events.addEvent(
  id: id,
  groupId: world.groupId,
  creatorId: jordan.id,
  title: 'Lunch',
  start: const StartsOn(december12),
);

void main() {
  test('Create opened before the group was known sends to the group once it '
      'is', () async {
    final world = FormWorld();
    final form = readyToSend(world, FakeIdMaker(['picked-id']), group: false);

    form.target = NewEventIn(world.groupId);
    final outcome = await form.save();
    expect(outcome, isA<EventSaved>());
    expect((outcome as EventSaved).eventId, 'picked-id');
    expect(world.events.created.single.groupId, world.groupId);
  });

  test('with no group it can\'t send, and a later one still keeps the id it '
      'picked', () async {
    final world = FormWorld();
    final ids = FakeIdMaker(['picked-1', 'picked-2']);
    final form = readyToSend(world, ids, group: false);
    expect(await form.save(), isA<EventNotSaved>());
    form.target = NewEventIn(world.groupId);
    await form.save();
    expect(ids.handedOut, ['picked-1']);
    expect(world.events.created.single.eventId, 'picked-1');
  });

  test('Edit picks no id', () {
    final world = FormWorld();
    final ids = FakeIdMaker(['picked-1']);
    final form = EventForm(
      target: ChangesTo(world.addSamsEvent()),
      events: world.events,
      zone: () => FakeTimeZone.central,
      zoneName: () async => 'America/Chicago',
      ids: ids,
    );
    addTearDown(form.dispose);
    expect(ids.handedOut, isEmpty);
  });

  group('an id another event has (RD008)', () {
    test('is sent again once with a fresh id, unseen, and that id is the '
        'event\'s', () async {
      final world = FormWorld();
      jordansEventHas(world, 'taken');
      final ids = FakeIdMaker(['taken', 'fresh']);
      final form = readyToSend(world, ids);

      final outcome = await form.save();
      expect(outcome, isA<EventSaved>());
      expect((outcome as EventSaved).eventId, 'fresh');
      expect(
        [for (final sent in world.events.created) sent.eventId],
        ['taken', 'fresh'],
      );
      expect(world.events.eventWith('fresh')!.creatorId, sam.id);
      expect(world.events.eventWith('fresh')!.title, 'Friendsgiving');
      expect(world.events.eventWith('taken')!.creatorId, jordan.id);
      expect(world.events.eventWith('taken')!.title, 'Lunch');
    });

    test('taken again is not sent a third time, and says it couldn\'t '
        'send', () async {
      final world = FormWorld();
      jordansEventHas(world, 'taken');
      jordansEventHas(world, 'taken too');
      final ids = FakeIdMaker(['taken', 'taken too', 'unused']);
      final form = readyToSend(world, ids);

      final outcome = await form.save();
      expect(outcome, isA<EventNotSaved>());
      expect((outcome as EventNotSaved).problem, EventsProblem.idTaken);
      expect(
        [for (final sent in world.events.created) sent.eventId],
        ['taken', 'taken too'],
      );
      expect(ids.handedOut, ['taken', 'taken too']);
    });

    test('a Retry after a fresh id\'s send failed sends that fresh id, so '
        'it still makes one event', () async {
      final world = FormWorld();
      jordansEventHas(world, 'taken');
      final ids = FakeIdMaker(['taken', 'fresh']);
      final form = readyToSend(world, ids);

      // The fresh id's send seems to fail: no answer comes back.
      var sends = 0;
      world.events.createFailureFor = (eventId) =>
          eventId == 'fresh' && ++sends == 1
          ? const EventsFailure(EventsProblem.unreachable)
          : null;
      expect(await form.save(), isA<EventNotSaved>());
      final retried = await form.save();
      expect((retried as EventSaved).eventId, 'fresh');
      expect(
        [for (final sent in world.events.created) sent.eventId],
        ['taken', 'fresh', 'fresh'],
      );
      expect(ids.handedOut, ['taken', 'fresh']);
    });

    test('any other problem is not sent again', () async {
      final world = FormWorld();
      final ids = FakeIdMaker(['picked-1', 'picked-2']);
      final form = readyToSend(world, ids);
      world.events.createFailure = const EventsFailure(
        EventsProblem.unreachable,
      );

      final outcome = await form.save();
      expect((outcome as EventNotSaved).problem, EventsProblem.unreachable);
      expect(world.events.created, hasLength(1));
      expect(ids.handedOut, ['picked-1']);
    });
  });
}
