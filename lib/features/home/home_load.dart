import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../crew/crew_group.dart';
import '../events/event_order.dart';
import '../events/event_summary.dart';

/// What Home shows once it has loaded.
enum HomeShape {
  /// A group with no event at all yet: the group card and the two Get
  /// started steps (MvpHomeNew, MvpHomeNewJoined).
  newGroup,

  /// The soonest upcoming event that isn't cancelled, as Up next (MvpHome).
  upNext,

  /// Every event is over, or every one still to come is cancelled: "No
  /// plans yet" with Start an event (Sprint 2, decision 9).
  allOver,
}

/// Home's three reads together: the group, whether it has any event at
/// all, and its upcoming events. Home shows once all three have landed, and
/// the error state when any of them failed with nothing to show. A failed
/// pull down keeps each read's last value, so Home stays.
@immutable
class HomeLoad {
  const HomeLoad({
    required this.group,
    required this.hasAnyEvent,
    required this.upcoming,
  });

  final AsyncValue<CrewGroup> group;
  final AsyncValue<bool> hasAnyEvent;
  final AsyncValue<List<EventSummary>> upcoming;

  List<AsyncValue<Object>> get _reads => [group, hasAnyEvent, upcoming];

  /// All three have something to show.
  bool get hasContent => _reads.every((read) => read.hasValue);

  /// One of them failed and has nothing to show.
  bool get failed => _reads.any((read) => read.hasError && !read.hasValue);

  /// One of them is loading, the first time or again.
  bool get working => _reads.any((read) => read.isLoading);

  /// Whether the group is known to have no event yet, before the rest has
  /// landed: its skeleton is the new group's.
  bool get knownNewGroup => hasAnyEvent.value == false;

  /// What Home shows, once [hasContent]. An upcoming event wins, so one
  /// made between the two reads still shows; a cancelled one is never Up
  /// next.
  HomeShape get shape {
    if (upNextOf(upcoming.requireValue) != null) return HomeShape.upNext;
    return hasAnyEvent.requireValue ? HomeShape.allOver : HomeShape.newGroup;
  }
}
