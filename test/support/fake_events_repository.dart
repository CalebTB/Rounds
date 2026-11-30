import 'dart:async';

import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/core/config/event_limits.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/event_detail.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/events/event_repeat.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/events_repository.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import 'fake_clock.dart';
import 'fake_crew_repository.dart';
import 'fake_limits_repository.dart';

/// The events in memory, following the server's rules: only the group's
/// members read an event or its answers (anyone else finds none), anyone in
/// the group can make one (decision 5), only its host changes it, a member
/// answers for themselves only, and a name empty once trimmed or a text
/// over [limits] is refused, counted in code points. Only the host cancels
/// an event; a cancelled one can't be answered or edited (RD015), and one
/// whose names are [drawn] can't be cancelled (RD009).
///
/// Each event's day ends ([Event.endsAt]) at midnight after it in [zone],
/// as the server ends it in the event's own zone: give it the phone's
/// zone, as the app sends its own, and "upcoming" is the phone's.
///
/// [caller] says who is signed in, as `auth.uid()` does on the server, and
/// [groupOf] which group a person is in, as `memberships` does: pass
/// `crew.groupOf`, or use [FakeEventsRepository.forCrew].
///
/// Each `…Failure` makes that write fail with it, and each `…Error` that
/// read; [createFailureFor] makes a send with one id fail. While [hold] is set every call waits on it first; while
/// [answerHold] is set only answers do, so a test can see an answer that is
/// still saving while the page reads freely. [clock] stamps when an event
/// was made.
///
/// Answers carry guests as the server keeps them: 0 for anything but
/// going, and a number past `limits.plusOnesMax` refused (23514). Live
/// answers ([answerChanges], [groupAnswerChanges]) are heard only when a
/// test says so with [announce], and [listening] says who is listening.
class FakeEventsRepository implements EventsRepository {
  FakeEventsRepository({
    required this.caller,
    required this.groupOf,
    Clock? clock,
    this.limits = fakeEventLimits,
    this.zone = const SystemTimeZone(),
  }) : clock = clock ?? FakeClock(testToday);

  /// The events of [crew]'s groups, with membership as [crew] has it.
  factory FakeEventsRepository.forCrew(
    FakeCrewRepository crew, {
    required String? Function() caller,
    Clock? clock,
    PhoneTimeZone zone = const SystemTimeZone(),
  }) => FakeEventsRepository(
    caller: caller,
    groupOf: crew.groupOf,
    clock: clock ?? crew.clock,
    zone: zone,
  );

  final String? Function() caller;
  final String? Function(String personId) groupOf;
  final Clock clock;
  EventLimits limits;

  /// The zone each event's day ends in.
  final PhoneTimeZone zone;

  /// The events whose Secret Santa names are drawn: cancelling one is
  /// refused (RD009).
  final drawn = <String>{};

  Object? upcomingError;
  Object? pastError;
  Object? hasAnyError;
  Object? eventError;
  EventsFailure? createFailure;

  /// The failure for a send with this id, or null to let it through.
  EventsFailure? Function(String eventId)? createFailureFor;
  EventsFailure? updateFailure;
  EventsFailure? answerFailure;
  EventsFailure? cancelFailure;
  Completer<void>? hold;
  Completer<void>? answerHold;

  /// What was asked, in order.
  final upcomingAsked = <({String groupId, DateTime now})>[];
  final hasAnyAsked = <String>[];
  final pastAsked = <({String groupId, DateTime now, int limit})>[];
  final eventsAsked = <String>[];
  final created =
      <
        ({String groupId, EventDraft draft, String eventId, String? zoneName})
      >[];
  final updated = <({String eventId, EventDraft draft, String? zoneName})>[];
  final cancelled = <String>[];
  final answered =
      <
        ({String eventId, String personId, RsvpResponse response, int? guests})
      >[];

  /// Who listens live now: an event's id for each [answerChanges], and
  /// `group:<id>` for each [groupAnswerChanges].
  final listening = <String>[];

  final _announced = StreamController<String>.broadcast();

  final _events = <String, _FakeEvent>{};
  var _made = 0;

  /// Puts an event in place, as if [creatorId] had made it, with [id] or
  /// the next `event-<n>`. Returns its id.
  String addEvent({
    String? id,
    required String groupId,
    required String creatorId,
    required String title,
    required EventStart start,
    String? note,
    String? placeName,
    String? address,
    bool secretSanta = false,
    DateTime? createdAt,
    EventRepeat? repeat,
    bool cancelled = false,
    String? timeZone,
    PhoneTimeZone? dayZone,
  }) {
    id ??= 'event-${++_made}';
    final madeIn = dayZone ?? zone;
    _events[id] = _FakeEvent(madeIn,
      Event(
        id: id,
        groupId: groupId,
        creatorId: creatorId,
        title: title,
        note: note,
        start: start,
        endsAt: _endOfDay(start, madeIn),
        placeName: placeName,
        address: address,
        secretSanta: secretSanta,
        createdAt: (createdAt ?? clock.now()).toUtc(),
        repeat: repeat,
        timeZone: timeZone,
        status: cancelled ? EventStatus.cancelled : EventStatus.scheduled,
        cancelledAt: cancelled ? clock.now().toUtc() : null,
      ),
    );
    return id;
  }

  /// Midnight after [start]'s day in [dayZone], the zone the event was made
  /// in, as `set_ends_at` works it out from the event's own `time_zone`.
  DateTime _endOfDay(EventStart start, PhoneTimeZone dayZone) {
    final day = start.dayIn(dayZone);
    return dayZone.momentAt(
      CalendarDay.of(day.toDateTime().add(const Duration(days: 1))),
    );
  }

  /// Puts [personId]'s answer in place, as a friend answering on another
  /// phone would, with [guests] when going. It becomes the latest answer.
  void putAnswer(
    String eventId,
    String personId,
    RsvpResponse response, {
    int? guests,
  }) {
    final stored = _events[eventId]!;
    stored.answers
      ..remove(personId)
      ..[personId] = response;
    if (response != RsvpResponse.going) {
      stored.guests.remove(personId);
    } else if (guests != null) {
      if (guests == 0) {
        stored.guests.remove(personId);
      } else {
        stored.guests[personId] = guests;
      }
    }
  }

  /// Tells everyone listening live to [eventId], and to its group, that an
  /// answer changed, as Realtime does after a friend answers.
  void announce(String eventId) => _announced.add(eventId);

  /// [putAnswer], then [announce]: a friend answering on their own phone
  /// while this one listens.
  void answerLive(
    String eventId,
    String personId,
    RsvpResponse response, {
    int? guests,
  }) {
    putAnswer(eventId, personId, response, guests: guests);
    announce(eventId);
  }

  /// The guests each person brings to the event with [id], as stored now.
  Map<String, int> guestsTo(String id) => Map.of(_events[id]!.guests);

  @override
  Stream<void> answerChanges(String eventId) =>
      _listen(eventId, (id) => id == eventId);

  @override
  Stream<void> groupAnswerChanges(String groupId) =>
      _listen('group:$groupId', (id) => _events[id]?.event.groupId == groupId);

  Stream<void> _listen(String who, bool Function(String eventId) hears) {
    StreamSubscription<String>? heard;
    late final StreamController<void> out;
    out = StreamController<void>(
      onListen: () {
        listening.add(who);
        heard = _announced.stream.where(hears).listen((_) => out.add(null));
      },
      onCancel: () async {
        listening.remove(who);
        await heard?.cancel();
      },
    );
    return out.stream;
  }

  /// Cancels the event as [hostId] would on their own phone.
  Future<void> cancelAs(String eventId, String hostId) async {
    final before = _cancelledBy;
    _cancelledBy = hostId;
    try {
      await cancel(eventId);
      cancelled.removeLast();
    } finally {
      _cancelledBy = before;
    }
  }

  String? _cancelledBy;

  /// What the server's `make_next_repeats` does for weekly repeats: every
  /// repeating event whose day has ended by the clock, with no later event
  /// in its series, gets the next one, [every] weeks on at the same clock
  /// time in the zone the event was made in (the fixed zones of tests have
  /// no daylight saving: that
  /// is the database's and the local stack's tests). A copy has the same
  /// host, group, place, note, repeat and series, no Secret Santa and no
  /// replies. Returns the ids it made.
  List<String> makeNextRepeats() {
    final now = clock.now();
    final made = <String>[];
    for (final stored in _events.values.toList()) {
      final tip = stored.event;
      final repeat = tip.repeat;
      if (repeat == null || repeat.unit != RepeatUnit.week) continue;
      if (tip.endsAt.isAfter(now)) continue;
      final series = tip.seriesId ?? tip.id;
      final later = _events.values.any(
        (each) =>
            (each.event.seriesId ?? each.event.id) == series &&
            each.event.endsAt.isAfter(tip.endsAt),
      );
      if (later) continue;
      final tipZone = stored.dayZone;
      final day = CalendarDay.of(
        tip.start
            .dayIn(tipZone)
            .toDateTime()
            .add(Duration(days: 7 * repeat.every)),
      );
      final at = tip.start.timeIn(tipZone);
      final start = at == null
          ? StartsOn(day) as EventStart
          : StartsAt(tipZone.momentAt(day, at));
      final id = addEvent(
        groupId: tip.groupId,
        creatorId: tip.creatorId,
        title: tip.title,
        start: start,
        note: tip.note,
        placeName: tip.placeName,
        address: tip.address,
        repeat: repeat,
        timeZone: tip.timeZone,
        dayZone: tipZone,
      );
      _events[id]!.event = Event(
        id: id,
        groupId: tip.groupId,
        creatorId: tip.creatorId,
        title: tip.title,
        note: tip.note,
        start: start,
        endsAt: _endOfDay(start, tipZone),
        placeName: tip.placeName,
        address: tip.address,
        secretSanta: false,
        createdAt: now.toUtc(),
        repeat: repeat,
        timeZone: tip.timeZone,
        seriesId: series,
      );
      made.add(id);
    }
    return made;
  }

  /// The event with [id] as stored now, whoever asks, or null.
  Event? eventWith(String id) => _events[id]?.event;

  /// Every answer to the event with [id] as stored now, in the order they
  /// were last given.
  Map<String, RsvpResponse> answersTo(String id) =>
      Map.of(_events[id]!.answers);

  @override
  Future<List<EventDetail>> upcoming(String groupId, DateTime now) async {
    upcomingAsked.add((groupId: groupId, now: now));
    await hold?.future;
    final failure = upcomingError;
    if (failure != null) throw failure;
    if (groupOf(_me()) != groupId) return [];
    return [
      for (final stored in _events.values)
        if (stored.event.groupId == groupId && !stored.event.isPastAt(now))
          stored.detail,
    ];
  }

  @override
  Future<List<EventDetail>> past(
    String groupId,
    DateTime now, {
    required int limit,
  }) async {
    pastAsked.add((groupId: groupId, now: now, limit: limit));
    await hold?.future;
    final failure = pastError;
    if (failure != null) throw failure;
    if (groupOf(_me()) != groupId) return [];
    final over = [
      for (final stored in _events.values)
        if (stored.event.groupId == groupId && stored.event.isPastAt(now))
          stored.detail,
    ]..sort((a, b) => b.event.endsAt.compareTo(a.event.endsAt));
    return over.take(limit).toList();
  }

  @override
  Future<bool> hasAnyEvent(String groupId) async {
    hasAnyAsked.add(groupId);
    await hold?.future;
    final failure = hasAnyError;
    if (failure != null) throw failure;
    if (groupOf(_me()) != groupId) return false;
    return _events.values.any((stored) => stored.event.groupId == groupId);
  }

  @override
  Future<EventDetail> event(String eventId) async {
    eventsAsked.add(eventId);
    await hold?.future;
    final failure = eventError;
    if (failure != null) throw failure;
    return _visible(eventId, _me()).detail;
  }

  @override
  Future<String> create(
    String groupId,
    EventDraft draft, {
    required PhoneTimeZone zone,
    String? zoneName,
    required String eventId,
  }) async {
    created.add((
      groupId: groupId,
      draft: draft,
      eventId: eventId,
      zoneName: zoneName,
    ));
    await hold?.future;
    final failure = createFailure ?? createFailureFor?.call(eventId);
    if (failure != null) throw failure;
    final me = _me();
    if (groupOf(me) != groupId) {
      throw const EventsFailure(EventsProblem.notAMember);
    }
    // The same id again, the caller's event in that group: that event,
    // unchanged, as the server returns it (decision 23). Anyone else's id
    // is taken (RD008).
    final made = _events[eventId]?.event;
    if (made != null) {
      if (made.creatorId == me && made.groupId == groupId) return eventId;
      throw const EventsFailure(EventsProblem.idTaken);
    }
    _check(draft);
    return addEvent(
      id: eventId,
      groupId: groupId,
      creatorId: me,
      title: draft.title,
      start: draft.startIn(zone),
      note: draft.note,
      placeName: draft.placeName,
      address: draft.address,
      secretSanta: draft.secretSanta,
      repeat: draft.repeat,
      timeZone: zoneName ?? 'UTC',
      dayZone: zone,
    );
  }

  @override
  Future<void> update(
    String eventId,
    EventDraft draft, {
    required PhoneTimeZone zone,
    String? zoneName,
  }) async {
    updated.add((eventId: eventId, draft: draft, zoneName: zoneName));
    await hold?.future;
    final failure = updateFailure;
    if (failure != null) throw failure;
    final me = _me();
    final stored = _visible(eventId, me);
    final was = stored.event;
    if (was.creatorId != me) {
      throw const EventsFailure(EventsProblem.notFound);
    }
    if (was.isCancelled) throw const EventsFailure(EventsProblem.cancelled);
    _check(draft);
    final start = draft.startIn(zone);
    stored.dayZone = zone;
    stored.event = Event(
      id: was.id,
      groupId: was.groupId,
      creatorId: was.creatorId,
      title: draft.title,
      note: draft.note,
      start: start,
      endsAt: _endOfDay(start, zone),
      placeName: draft.placeName,
      address: draft.address,
      secretSanta: draft.secretSanta,
      createdAt: was.createdAt,
      repeat: draft.repeat,
      timeZone: zoneName ?? was.timeZone,
      seriesId: was.seriesId,
    );
  }

  @override
  Future<void> cancel(String eventId) async {
    cancelled.add(eventId);
    await hold?.future;
    final failure = cancelFailure;
    if (failure != null) throw failure;
    final me = _cancelledBy ?? _me();
    final stored = _visible(eventId, me);
    final was = stored.event;
    if (was.creatorId != me) {
      throw const EventsFailure(EventsProblem.notFound);
    }
    if (was.isCancelled) return;
    if (drawn.contains(eventId)) {
      throw const EventsFailure(EventsProblem.alreadyDrawn);
    }
    stored.event = Event(
      id: was.id,
      groupId: was.groupId,
      creatorId: was.creatorId,
      title: was.title,
      note: was.note,
      start: was.start,
      endsAt: was.endsAt,
      placeName: was.placeName,
      address: was.address,
      secretSanta: was.secretSanta,
      createdAt: was.createdAt,
      repeat: was.repeat,
      timeZone: was.timeZone,
      seriesId: was.seriesId,
      status: EventStatus.cancelled,
      cancelledAt: clock.now().toUtc(),
    );
  }

  @override
  Future<void> answer(
    String eventId, {
    required String personId,
    required RsvpResponse response,
    int? guests,
  }) async {
    answered.add((
      eventId: eventId,
      personId: personId,
      response: response,
      guests: guests,
    ));
    await hold?.future;
    await answerHold?.future;
    final failure = answerFailure;
    if (failure != null) throw failure;
    final me = _me();
    if (_visible(eventId, me).event.isCancelled) {
      throw const EventsFailure(EventsProblem.cancelled);
    }
    // The access rules take an answer from its own person only.
    if (personId != me) throw const EventsFailure(EventsProblem.notFound);
    if (guests != null && (guests < 0 || guests > limits.plusOnesMax)) {
      throw const EventsFailure(EventsProblem.refused);
    }
    putAnswer(eventId, personId, response, guests: guests);
  }

  /// The event, when [me] is in its group; as on the server, anyone else
  /// can't see it at all.
  _FakeEvent _visible(String eventId, String me) {
    final stored = _events[eventId];
    if (stored == null || groupOf(me) != stored.event.groupId) {
      throw const EventsFailure(EventsProblem.notFound);
    }
    return stored;
  }

  /// The server's checks on what is saved (23514).
  void _check(EventDraft draft) {
    bool over(String? text, int max) => (text?.runes.length ?? 0) > max;
    if (draft.title.isEmpty ||
        over(draft.title, limits.title) ||
        over(draft.placeName, limits.placeName) ||
        over(draft.address, limits.address) ||
        over(draft.note, limits.note)) {
      throw const EventsFailure(EventsProblem.refused);
    }
  }

  /// Who is calling. Nobody signed in is notFound, as on the server
  /// (`EventsProblem`).
  String _me() {
    final me = caller();
    if (me == null) throw const EventsFailure(EventsProblem.notFound);
    return me;
  }
}

class _FakeEvent {
  _FakeEvent(this.dayZone, this.event);

  /// The zone its day ends in: the zone of the phone that made or last
  /// edited it, as the server keeps the event's own `time_zone`.
  PhoneTimeZone dayZone;

  Event event;

  /// By person, in the order they were last given.
  final answers = <String, RsvpResponse>{};

  /// By person, for those going with guests.
  final guests = <String, int>{};

  EventDetail get detail => EventDetail(
    event: event,
    answers: Map.of(answers),
    guests: Map.of(guests),
  );
}
