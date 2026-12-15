import 'dart:async';

import 'package:rounds/features/waiting/auto/auto_nudges.dart';
import 'package:rounds/features/waiting/auto/auto_nudges_repository.dart';

/// Events' automatic nudges in memory, by event id: off, every 2 days, for
/// an event nobody set (nudges-1).
class FakeAutoNudgesRepository implements AutoNudgesRepository {
  FakeAutoNudgesRepository({Map<String, AutoNudges>? events})
    : events = {...?events};

  final Map<String, AutoNudges> events;

  /// Each save, in order.
  final saves = <({String eventId, AutoNudges nudges})>[];

  /// Thrown by reads, and by saves, while set.
  Object? readFailure;
  Object? saveFailure;

  /// Holds each save until completed.
  Completer<void>? hold;
  int reads = 0;

  @override
  Future<AutoNudges> read(String eventId) async {
    reads++;
    final refused = readFailure;
    if (refused != null) throw refused;
    return events[eventId] ?? AutoNudges.off;
  }

  @override
  Future<void> save(String eventId, AutoNudges nudges) async {
    saves.add((eventId: eventId, nudges: nudges));
    await hold?.future;
    final refused = saveFailure;
    if (refused != null) throw refused;
    events[eventId] = nudges;
  }
}
