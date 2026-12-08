import 'dart:async';

import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/poll/poll_draft.dart';
import 'package:rounds/features/poll/polls_repository.dart';

import 'fake_events_repository.dart';
import 'fake_limits_repository.dart';

/// Date polls in memory, kept in [events] and following the server's
/// rules (Sprint 7): a poll needs a name and `poll_min_days` to
/// `poll_max_days` days, none already over in the phone's zone; anyone in
/// a group can vote until the pick, the host included; only the host
/// picks, a day not yet over; a cancelled poll takes no vote or pick
/// (RD015), a picked one no vote and no other day (RD019).
///
/// Each `…Failure` makes that write fail with it. While [hold] is set every
/// call waits on it first; while [voteHold] is set only votes do, so a test
/// can see a vote still saving.
class FakePollsRepository implements PollsRepository {
  FakePollsRepository(this.events, {this.limits = fakePollLimits});

  final FakeEventsRepository events;
  var limits = fakePollLimits;

  EventsFailure? createFailure;
  EventsFailure? voteFailure;
  EventsFailure? pickFailure;
  Completer<void>? hold;
  Completer<void>? voteHold;

  /// What was asked, in order.
  final created =
      <({PollDraft draft, String groupId, String zoneName, String eventId})>[];
  final voted = <({String optionId, bool available})>[];
  final picked = <({String eventId, String optionId})>[];

  @override
  Future<String> createPoll(
    PollDraft draft, {
    required String groupId,
    required String zoneName,
    required String eventId,
  }) async {
    created.add((
      draft: draft,
      groupId: groupId,
      zoneName: zoneName,
      eventId: eventId,
    ));
    await hold?.future;
    final failure = createFailure;
    if (failure != null) throw failure;
    final me = _me();
    if (!events.isMember(me, groupId)) {
      throw const EventsFailure(EventsProblem.notAMember);
    }
    final made = events.eventWith(eventId);
    if (made != null) {
      if (made.creatorId == me && made.groupId == groupId) return eventId;
      throw const EventsFailure(EventsProblem.idTaken);
    }
    final limit = events.limits;
    bool over(String? text, int max) => (text?.runes.length ?? 0) > max;
    if (draft.title.isEmpty ||
        draft.days.length < limits.minDays ||
        draft.days.length > limits.maxDays ||
        over(draft.title, limit.title) ||
        over(draft.placeName, limit.placeName) ||
        over(draft.address, limit.address) ||
        over(draft.note, limit.note)) {
      throw const EventsFailure(EventsProblem.refused);
    }
    final today = CalendarDay.of(events.zone.wallClock(events.clock.now()));
    if (draft.days.any((day) => day.isBefore(today))) {
      throw const EventsFailure(EventsProblem.dayPassed);
    }
    return events.addPoll(
      id: eventId,
      groupId: groupId,
      creatorId: me,
      title: draft.title,
      days: draft.days,
      time: draft.time,
      note: draft.note,
      placeName: draft.placeName,
      address: draft.address,
      timeZone: zoneName,
    );
  }

  @override
  Future<void> vote(String optionId, {required bool available}) async {
    voted.add((optionId: optionId, available: available));
    await hold?.future;
    await voteHold?.future;
    final failure = voteFailure;
    if (failure != null) throw failure;
    final me = _me();
    final eventId = _eventOf(optionId, me);
    final event = events.eventWith(eventId)!;
    if (event.isCancelled) throw const EventsFailure(EventsProblem.cancelled);
    if (!event.isPolling) throw const EventsFailure(EventsProblem.pollClosed);
    events.putVote(eventId, optionId, me, available: available);
  }

  @override
  Future<void> pick(String eventId, String optionId) async {
    picked.add((eventId: eventId, optionId: optionId));
    await hold?.future;
    final failure = pickFailure;
    if (failure != null) throw failure;
    final me = _me();
    final event = events.eventWith(eventId);
    if (event == null ||
        !events.isMember(me, event.groupId) ||
        event.creatorId != me) {
      throw const EventsFailure(EventsProblem.notFound);
    }
    if (event.isCancelled) throw const EventsFailure(EventsProblem.cancelled);
    final option = events
        .optionsOf(eventId)
        .where((each) => each.id == optionId)
        .firstOrNull;
    if (option == null) throw const EventsFailure(EventsProblem.notFound);
    if (!event.isPolling) {
      if (event.start == option.start) return;
      throw const EventsFailure(EventsProblem.pollClosed);
    }
    final dayZone = events.dayZoneOf(eventId);
    final today = CalendarDay.of(dayZone.wallClock(events.clock.now()));
    if (option.start.dayIn(dayZone).isBefore(today)) {
      throw const EventsFailure(EventsProblem.dayPassed);
    }
    events.putPick(eventId, optionId);
  }

  /// The poll [optionId] belongs to, when [me] is in its group.
  String _eventOf(String optionId, String me) {
    for (final eventId in events.eventIds) {
      final event = events.eventWith(eventId)!;
      if (!events.isMember(me, event.groupId)) continue;
      if (events.optionsOf(eventId).any((each) => each.id == optionId)) {
        return eventId;
      }
    }
    throw const EventsFailure(EventsProblem.notFound);
  }

  String _me() {
    final me = events.caller();
    if (me == null) throw const EventsFailure(EventsProblem.notFound);
    return me;
  }
}
