import 'dart:async';

import 'package:rounds/features/waiting/event_waiting.dart';
import 'package:rounds/features/waiting/waiting_ask.dart';
import 'package:rounds/features/waiting/waiting_failure.dart';
import 'package:rounds/features/waiting/waiting_repository.dart';

/// Who hasn't in memory (nudges-1): each event's lists as [put] them, and
/// nobody waiting on any other. Each Nudge all is kept in [nudgedAll], with
/// the lists it was about; it nudges everyone on them, and a second one on
/// the same event inside 24 hours of [now] is refused with tooSoon, as the
/// server's would be.
///
/// [readFailure] makes every read fail with it, [nudgeFailure] every Nudge
/// all. While [nudgeHold] is set every Nudge all waits on it first.
class FakeWaitingRepository implements WaitingRepository {
  FakeWaitingRepository({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final _waiting = <String, EventWaiting>{};

  /// Each Nudge all: the event, and the lists asked for (null for all).
  final nudgedAll = <({String eventId, Set<WaitingAsk>? asks})>[];

  WaitingProblem? readFailure;
  WaitingProblem? nudgeFailure;
  Completer<void>? nudgeHold;

  /// How many times the lists have been read.
  int reads = 0;

  /// Puts [eventId]'s lists.
  void put(String eventId, EventWaiting waiting) => _waiting[eventId] = waiting;

  @override
  Future<EventWaiting> read(String eventId) async {
    reads++;
    final failure = readFailure;
    if (failure != null) throw WaitingFailure(failure);
    return _waiting[eventId] ?? const EventWaiting();
  }

  @override
  Future<NudgeAllSent> nudgeAll(String eventId, {Set<WaitingAsk>? asks}) async {
    await nudgeHold?.future;
    final failure = nudgeFailure;
    if (failure != null) throw WaitingFailure(failure);
    final waiting = _waiting[eventId] ?? const EventWaiting();
    final now = _now().toUtc();
    final back = waiting.nudgeAllBackAt;
    if (back != null && back.isAfter(now)) {
      throw WaitingFailure(WaitingProblem.tooSoon, backAt: back);
    }
    final lists = asks ?? WaitingAsk.values.toSet();
    final people = {
      for (final ask in lists)
        for (final person in waiting.listOf(ask)) person.id,
    };
    if (people.isEmpty) {
      throw const WaitingFailure(WaitingProblem.nothingToNudge);
    }
    nudgedAll.add((eventId: eventId, asks: asks));
    final backAt = now.add(const Duration(hours: 24));
    _waiting[eventId] = EventWaiting(
      answer: waiting.answer,
      pay: waiting.pay,
      bring: waiting.bring,
      peopleCount: waiting.peopleCount,
      nudgeAllBackAt: backAt,
    );
    return (nudged: people.length, backAt: backAt);
  }
}
