import 'dart:async';

import 'package:rounds/core/clock/clock.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_repository.dart';

/// The bell's list in memory: the signed-in person's rows, when they last
/// opened it, and the events still waiting on their answer or vote. Empty, never
/// opened, by default.
///
/// [hold], while set, keeps every read waiting; [failure], while set,
/// fails every call with it. Counts the calls, so a test can see what was
/// asked.
class FakeInboxRepository implements InboxRepository {
  FakeInboxRepository({
    List<InboxItem>? items,
    this.seenAt,
    Clock? clock,
    Set<String>? waitingRsvp,
    Set<String>? waitingSanta,
    Set<String>? waitingPoll,
  }) : items = [...?items],
       _clock = clock,
       waitingRsvp = {...?waitingRsvp},
       waitingSanta = {...?waitingSanta},
       waitingPoll = {...?waitingPoll};

  final List<InboxItem> items;
  final Clock? _clock;

  /// When the list was last opened, or null for never.
  DateTime? seenAt;

  /// The events whose RSVP still waits on the caller.
  final Set<String> waitingRsvp;

  /// The events whose Secret Santa answer still waits on the caller.
  final Set<String> waitingSanta;

  /// The date polls still waiting on the caller's vote.
  final Set<String> waitingPoll;

  Completer<void>? hold;
  Object? failure;

  int marks = 0;
  int counts = 0;
  int reads = 0;

  Future<void> _wait() async {
    await hold?.future;
    final fail = failure;
    if (fail != null) throw fail;
  }

  List<InboxItem> get _newestFirst =>
      [...items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<List<InboxItem>> recent({
    int limit = InboxRepository.listLimit,
  }) async {
    reads++;
    await _wait();
    return _newestFirst.take(limit).toList();
  }

  @override
  Future<DateTime?> markSeen() async {
    marks++;
    await _wait();
    final before = seenAt;
    seenAt = (_clock?.now() ?? DateTime.now()).toUtc();
    return before;
  }

  @override
  Future<int> newCount({int limit = InboxRepository.listLimit}) async {
    counts++;
    await _wait();
    final seen = seenAt;
    return _newestFirst
        .take(limit)
        .where((item) => item.isNewSince(seen))
        .length;
  }

  @override
  Future<Unanswered> unanswered({
    required String personId,
    required Set<String> rsvpEvents,
    required Set<String> santaEvents,
    Set<String> pollEvents = const {},
    required DateTime now,
  }) async {
    await _wait();
    return (
      rsvp: rsvpEvents.intersection(waitingRsvp),
      santa: santaEvents.intersection(waitingSanta),
      poll: pollEvents.intersection(waitingPoll),
    );
  }
}
