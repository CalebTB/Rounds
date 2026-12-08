import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../crew/crew_group.dart';
import '../events/event.dart';
import '../events/event_detail.dart';
import '../events/event_summary.dart';
import '../events/rsvp_response.dart';

/// An event a cost can go on, as Add expense needs it: its title, its day
/// on this phone's calendar, whether it is over, and the active members
/// going, in the order they answered (MvpExpenseEvent). Guests aren't
/// counted, and nor is anyone who left the group.
@immutable
class ExpenseEventChoice {
  const ExpenseEventChoice({
    required this.id,
    required this.title,
    required this.goingIds,
    this.day,
    this.past = false,
    this.circleId,
  });

  /// [event] with [goingIds] as [crew]'s active members going, its day as
  /// [zone] has it, and [past] when its day is over.
  factory ExpenseEventChoice.of(
    Event event,
    List<String> goingIds,
    CrewGroup crew,
    PhoneTimeZone zone, {
    required bool past,
  }) => ExpenseEventChoice(
    id: event.id,
    title: event.title,
    day: event.start?.dayIn(zone),
    past: past,
    circleId: event.circleId,
    goingIds: [
      for (final id in goingIds)
        if (crew.member(id) != null) id,
    ],
  );

  /// [summary]'s event, from a list of upcoming or [past] events.
  factory ExpenseEventChoice.ofSummary(
    EventSummary summary,
    CrewGroup crew,
    PhoneTimeZone zone, {
    required bool past,
  }) => ExpenseEventChoice.of(
    summary.event,
    summary.goingIds,
    crew,
    zone,
    past: past,
  );

  /// [detail]'s event, read on its own: Add expense opened from it.
  factory ExpenseEventChoice.ofDetail(
    EventDetail detail,
    CrewGroup crew,
    PhoneTimeZone zone, {
    required DateTime now,
  }) => ExpenseEventChoice.of(
    detail.event,
    detail.idsAnswering(RsvpResponse.going),
    crew,
    zone,
    past: detail.event.isPastAt(now),
  );

  final String id;
  final String title;

  /// The event's day on this phone's calendar; null only for a cost's
  /// event read without its day (Change an expense before its event loads).
  final CalendarDay? day;

  /// Whether its day is over: the sheet says "went", not "going".
  final bool past;

  /// The active members going, who start picked.
  final List<String> goingIds;

  /// The circle the event is for, or null for the whole group: its cost
  /// is split only between the circle's people (Sprint 16.5).
  final String? circleId;

  /// Whether a cost can go on [event] (Caleb, Dec 1): it has a day, so it
  /// isn't an open poll, and it isn't cancelled. Past ones can.
  static bool takesCosts(Event event) =>
      !event.isCancelled && !event.isPolling && !event.hasNoDay;

  @override
  bool operator ==(Object other) =>
      other is ExpenseEventChoice &&
      other.id == id &&
      other.title == title &&
      other.day == day &&
      other.past == past &&
      other.circleId == circleId &&
      listEquals(other.goingIds, goingIds);

  @override
  int get hashCode =>
      Object.hash(id, title, day, past, circleId, Object.hashAll(goingIds));

  @override
  String toString() => 'ExpenseEventChoice($title, ${goingIds.length} going)';
}
