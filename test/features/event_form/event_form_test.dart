// The form's state on its own: what it sends, and to which group.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/event_form/event_form.dart';

import '../../support/fake_time_zone.dart';
import 'event_form_support.dart';

void main() {
  test('Create opened before the group was known sends to the group once it '
      'is', () async {
    final world = FormWorld();
    final form = EventForm(
      target: const NewEventIn(null),
      events: world.events,
      zone: () => FakeTimeZone.central,
      newId: () => 'picked-id',
    );
    addTearDown(form.dispose);
    form.title.text = 'Friendsgiving';
    form.pickDay(const CalendarDay(2026, 12, 12));

    form.target = NewEventIn(world.groupId);
    final outcome = await form.save();
    expect(outcome, isA<EventSaved>());
    expect((outcome as EventSaved).eventId, 'picked-id');
    expect(world.events.created.single.groupId, world.groupId);
  });

  test('with no group it can\'t send, and a later one still keeps the id it '
      'picked', () async {
    final world = FormWorld();
    var picks = 0;
    final form = EventForm(
      target: const NewEventIn(null),
      events: world.events,
      zone: () => FakeTimeZone.central,
      newId: () => 'picked-${++picks}',
    );
    addTearDown(form.dispose);
    form.title.text = 'Friendsgiving';
    form.pickDay(const CalendarDay(2026, 12, 12));
    expect(await form.save(), isA<EventNotSaved>());
    form.target = NewEventIn(world.groupId);
    await form.save();
    expect(picks, 1);
    expect(world.events.created.single.eventId, 'picked-1');
  });
}
