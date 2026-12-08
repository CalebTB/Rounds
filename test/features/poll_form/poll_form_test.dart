// Start a poll's form state: the days in order and once each, up to the
// most; Send within the limits; what is sent, the id kept for a Retry and
// picked again only when taken; and a phone that can't name its zone.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/config/poll_limits.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/event_form/event_form.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/poll_form/poll_form.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_id_maker.dart';
import '../../support/fake_polls_repository.dart';

const limits = PollLimits(minDays: 2, maxDays: 5);
const nov30 = CalendarDay(2026, 11, 30);
const dec4 = CalendarDay(2026, 12, 4);
const dec5 = CalendarDay(2026, 12, 5);

/// Sam's phone, in a group of all seven, with its polls in [polls].
class World {
  World({String? zoneName = 'America/Chicago'}) : _zoneName = zoneName {
    crew = FakeCrewRepository(caller: () => auth.current?.id)
      ..addGroup(
        name: 'The Usuals',
        members: [for (final person in testPeople) person.id],
      );
    events = FakeEventsRepository.forCrew(crew, caller: () => auth.current?.id);
    polls = FakePollsRepository(events);
  }

  final auth = FakeAuth.signedInAs(testPeople[0]);
  final ids = FakeIdMaker(const ['poll-1', 'poll-2']);
  final String? _zoneName;
  late final FakeCrewRepository crew;
  late final FakeEventsRepository events;
  late final FakePollsRepository polls;

  /// The selected group: Sam's.
  String? groupId() => crew.groupOf(testPeople[0].id);

  PollForm form({String? Function()? group}) => PollForm(
    polls: polls,
    groupId: group ?? groupId,
    zoneName: () async => _zoneName,
    ids: ids,
  );
}

void main() {
  test('days are kept in order, once each, and no more than the most', () {
    final form = World().form();
    addTearDown(form.dispose);
    var told = 0;
    form.addListener(() => told++);
    form
      ..addDay(dec5, limits)
      ..addDay(nov30, limits)
      ..addDay(dec4, limits);
    expect(form.days, [nov30, dec4, dec5]);
    expect(told, 3);
    form.addDay(dec4, limits);
    expect(form.days, [nov30, dec4, dec5]);
    expect(told, 3, reason: 'a day twice changes nothing');

    form
      ..addDay(const CalendarDay(2026, 12, 6), limits)
      ..addDay(const CalendarDay(2026, 12, 7), limits);
    expect(form.canAddDay(limits), isFalse);
    form.addDay(const CalendarDay(2026, 12, 8), limits);
    expect(form.days, hasLength(5));

    form.removeDay(dec4);
    expect(form.days, isNot(contains(dec4)));
    expect(form.canAddDay(limits), isTrue);
  });

  test('Send needs a name and the fewest days, up to the most', () {
    final form = World().form();
    addTearDown(form.dispose);
    expect(form.canSend(limits), isFalse);
    form.title.text = 'Game night';
    form.addDay(nov30, limits);
    expect(form.canSend(limits), isFalse, reason: 'one day');
    form.addDay(dec4, limits);
    expect(form.canSend(limits), isTrue);
    expect(form.canSend(const PollLimits(minDays: 3, maxDays: 5)), isFalse);
    form.title.text = '   ';
    expect(form.canSend(limits), isFalse);
  });

  test('anything typed or picked is an edit that Cancel asks about', () {
    final form = World().form();
    addTearDown(form.dispose);
    expect(form.hasEdits, isFalse);
    form.note.text = '  ';
    expect(form.hasEdits, isFalse, reason: 'blank');
    form.placeName.text = 'Sam’s';
    expect(form.hasEdits, isTrue);
    form.placeName.text = '';
    form.pickTime(const ClockTime(19, 0));
    expect(form.hasEdits, isTrue);
    form.clearTime();
    expect(form.hasEdits, isFalse);
    form.addDay(nov30, limits);
    expect(form.hasEdits, isTrue);
  });

  test(
    'send makes the poll with the draft, the zone and the form\'s id',
    () async {
      final world = World();
      final form = world.form();
      addTearDown(form.dispose);
      form
        ..title.text = ' Game night '
        ..addDay(dec4, limits)
        ..addDay(nov30, limits)
        ..pickTime(const ClockTime(19, 0))
        ..placeName.text = 'Sam’s'
        ..address.text = ''
        ..note.text = 'Bring a game.';
      final outcome = await form.send(limits);
      expect(outcome, isA<EventSaved>());
      expect((outcome as EventSaved).eventId, 'poll-1');
      final sent = world.polls.created.single;
      expect(sent.draft.title, 'Game night');
      expect(sent.draft.days, [nov30, dec4]);
      expect(sent.draft.time, const ClockTime(19, 0));
      expect(sent.draft.placeName, 'Sam’s');
      expect(sent.draft.address, isNull);
      expect(sent.draft.note, 'Bring a game.');
      expect(sent.zoneName, 'America/Chicago');
      expect(sent.groupId, world.groupId());
      expect(sent.eventId, 'poll-1');
    },
  );

  test('a send that can\'t yet be sent sends nothing', () async {
    final world = World();
    final form = world.form()..title.text = 'Game night';
    addTearDown(form.dispose);
    expect(await form.send(limits), isA<EventSaveSkipped>());
    expect(world.polls.created, isEmpty);
  });

  test('a failed send keeps its id for the Retry; a taken id is picked '
      'again once', () async {
    final world = World();
    final form = world.form()
      ..title.text = 'Game night'
      ..addDay(nov30, limits)
      ..addDay(dec4, limits);
    addTearDown(form.dispose);
    world.polls.createFailure = const EventsFailure(EventsProblem.unreachable);
    final failed = await form.send(limits);
    expect((failed as EventNotSaved).problem, EventsProblem.unreachable);
    world.polls.createFailure = null;

    // Another phone's event has the id meanwhile.
    world.events.addEvent(
      id: 'poll-1',
      groupId: world.crew.groupOf(testPeople[0].id)!,
      creatorId: testPeople[1].id,
      title: 'Jordan’s',
      start: const StartsOn(dec5),
    );
    final sent = await form.send(limits);
    expect((sent as EventSaved).eventId, 'poll-2');
    expect(world.polls.created.map((each) => each.eventId), [
      'poll-1',
      'poll-1',
      'poll-2',
    ]);
  });

  test(
    'a phone that can\'t name its zone can\'t get the poll through',
    () async {
      final world = World(zoneName: null);
      final form = world.form()
        ..title.text = 'Game night'
        ..addDay(nov30, limits)
        ..addDay(dec4, limits);
      addTearDown(form.dispose);
      final outcome = await form.send(limits);
      expect((outcome as EventNotSaved).problem, EventsProblem.unreachable);
      expect(world.polls.created, isEmpty);
    },
  );

  test('with no group selected the poll is not sent', () async {
    final world = World();
    final form = world.form(group: () => null)
      ..title.text = 'Game night'
      ..addDay(nov30, limits)
      ..addDay(dec4, limits);
    addTearDown(form.dispose);
    final outcome = await form.send(limits);
    expect((outcome as EventNotSaved).problem, EventsProblem.notAMember);
    expect(world.polls.created, isEmpty);
  });

  test('the poll goes to the selected group, one of two', () async {
    final world = World();
    final other = world.crew.addGroup(
      name: 'Climbers',
      members: [testPeople[0].id, testPeople[1].id],
    );
    final form = world.form(group: () => other)
      ..title.text = 'Crag day'
      ..addDay(nov30, limits)
      ..addDay(dec4, limits);
    addTearDown(form.dispose);
    expect(await form.send(limits), isA<EventSaved>());
    expect(world.polls.created.single.groupId, other);
    expect(world.events.eventWith('poll-1')!.groupId, other);
  });

  testWidgets('a second send while one runs sends nothing; a send that '
      'never answers gives up as unreachable', (tester) async {
    final world = World();
    final form = world.form()
      ..title.text = 'Game night'
      ..addDay(nov30, limits)
      ..addDay(dec4, limits);
    addTearDown(form.dispose);
    world.polls.hold = Completer<void>();
    EventSaveOutcome? first;
    unawaited(form.send(limits).then((outcome) => first = outcome));
    await tester.pump();
    expect(form.saving, isTrue);
    expect(await form.send(limits), isA<EventSaveSkipped>());
    expect(world.polls.created, hasLength(1));

    await tester.pump(LoadingTiming.giveUpAfter);
    expect((first! as EventNotSaved).problem, EventsProblem.unreachable);
    expect(form.saving, isFalse);
  });
}
