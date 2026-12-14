import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../events/event_start.dart';

/// What a grey system line in chat says happened: a plan change only
/// (Sprint 9, "Small grey lines for plan changes only"). The server writes
/// it from a snapshot in `event_messages.data`, never written-out words,
/// so each phone words it in its own zone and region.
///
/// A screen tells the kinds apart with a switch:
/// `switch (line) { ChatLineEdited() => …, ChatLinePicked() => …,
/// ChatLineCancelled() => …, ChatLineMadeEvent() => … }`.
///
/// From Chat piece 2 a crew chat has a line of its own: a headcount became
/// an event ([ChatLineMadeEvent]).
@immutable
sealed class ChatLine {
  const ChatLine({required this.actorId, required this.actorName});

  /// Who made the change: the person who edited, picked or cancelled, or
  /// the host when the server made it. Null when it wasn't kept.
  final String? actorId;

  /// Their name when the line was written, null when it wasn't kept.
  final String? actorName;

  /// The line in a system message's `data`, or null for one this build
  /// doesn't know (a later sprint's) or can't read: the thread leaves it
  /// out rather than fail.
  ///
  /// `data` always has `change` (`edited`, `picked` or `cancelled`),
  /// `actor_id` and `actor_name`. `edited` adds `changed` (`["time"]`,
  /// `["place"]` or both), the start after the edit (`starts_at`, UTC ISO
  /// 8601, or `starts_on`), `time_zone`, and `place_name` and `address`
  /// after the edit, either null once cleared. `picked` adds the picked
  /// day's start and `time_zone`.
  static ChatLine? fromData(Map<String, dynamic> data) {
    try {
      return _read(data);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  /// The line as the `data` [fromData] reads, for the copy kept on the
  /// phone (`ChatThreadCopy`).
  Map<String, Object?> toData() => {
    'actor_id': actorId,
    'actor_name': actorName,
    ...switch (this) {
      ChatLineEdited(
        :final time,
        :final place,
        :final start,
        :final placeName,
        :final address,
      ) =>
        {
          'change': 'edited',
          'changed': [if (time) 'time', if (place) 'place'],
          ..._startData(start),
          'place_name': placeName,
          'address': address,
        },
      ChatLinePicked(:final start) => {
        'change': 'picked',
        ..._startData(start),
      },
      ChatLineCancelled() => {'change': 'cancelled'},
      ChatLineMadeEvent(:final title, :final eventId, :final headcountId) => {
        'line': 'headcount_event',
        'title': title,
        'event_id': eventId,
        'headcount_id': headcountId,
      },
    },
  };

  static Map<String, Object?> _startData(EventStart start) => switch (start) {
    StartsAt(:final moment) => {'starts_at': moment.toIso8601String()},
    StartsOn(:final day) => {'starts_on': day.isoDate},
  };

  static ChatLine? _read(Map<String, dynamic> data) {
    final actorId = _text(data['actor_id']);
    final actorName = _text(data['actor_name']);
    if (data['line'] == 'headcount_event') {
      return ChatLineMadeEvent(
        actorId: actorId,
        actorName: actorName,
        title: data['title'] as String,
        eventId: data['event_id'] as String,
        headcountId: _text(data['headcount_id']),
      );
    }
    switch (data['change']) {
      case 'edited':
        final changed = data['changed'] as List<dynamic>;
        return ChatLineEdited(
          actorId: actorId,
          actorName: actorName,
          time: changed.contains('time'),
          place: changed.contains('place'),
          start: _start(data),
          placeName: _text(data['place_name']),
          address: _text(data['address']),
        );
      case 'picked':
        return ChatLinePicked(
          actorId: actorId,
          actorName: actorName,
          start: _start(data),
        );
      case 'cancelled':
        return ChatLineCancelled(actorId: actorId, actorName: actorName);
      default:
        return null;
    }
  }

  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value : null;

  static EventStart _start(Map<String, dynamic> data) {
    final at = data['starts_at'];
    if (at is String) return StartsAt(DateTime.parse(at));
    final on = data['starts_on'];
    if (on is String) return StartsOn(CalendarDay.parse(on));
    throw const FormatException('A chat line with no start');
  }
}

/// The host moved the event's time, its place, or both ("Jordan moved the
/// time to 5 PM", MvpChat). At least one of [time] and [place] is true.
final class ChatLineEdited extends ChatLine {
  const ChatLineEdited({
    required super.actorId,
    required super.actorName,
    required this.time,
    required this.place,
    required this.start,
    this.placeName,
    this.address,
  });

  /// Whether the start changed: its day, its time, or both.
  final bool time;

  /// Whether the place's name or address changed.
  final bool place;

  /// The start after the edit, whether or not it changed.
  final EventStart start;

  /// The place after the edit; both null when it was cleared.
  final String? placeName;
  final String? address;

  @override
  bool operator ==(Object other) =>
      other is ChatLineEdited &&
      other.actorId == actorId &&
      other.actorName == actorName &&
      other.time == time &&
      other.place == place &&
      other.start == start &&
      other.placeName == placeName &&
      other.address == address;

  @override
  int get hashCode =>
      Object.hash(actorId, actorName, time, place, start, placeName, address);
}

/// The host picked the day for a date poll, which is now an event (Sprint
/// 7's pick).
final class ChatLinePicked extends ChatLine {
  const ChatLinePicked({
    required super.actorId,
    required super.actorName,
    required this.start,
  });

  /// The day picked, with its time when it has one.
  final EventStart start;

  @override
  bool operator ==(Object other) =>
      other is ChatLinePicked &&
      other.actorId == actorId &&
      other.actorName == actorName &&
      other.start == start;

  @override
  int get hashCode => Object.hash(actorId, actorName, start);
}

/// The event was cancelled. The server deleted every message before
/// writing this line, so it is all the thread holds; posting is refused
/// after it, and reading still works (Caleb, Dec 2).
final class ChatLineCancelled extends ChatLine {
  const ChatLineCancelled({required super.actorId, required super.actorName});

  @override
  bool operator ==(Object other) =>
      other is ChatLineCancelled &&
      other.actorId == actorId &&
      other.actorName == actorName;

  @override
  int get hashCode => Object.hash(actorId, actorName);
}

/// A headcount became an event, in a crew chat (Chat piece 2, Builds 14):
/// "Priya made Lake day an event" (V2HeadcountDone). The server writes
/// `data {line: 'headcount_event', actor_id, actor_name, title, event_id,
/// headcount_id}` beside the event's card.
final class ChatLineMadeEvent extends ChatLine {
  const ChatLineMadeEvent({
    required super.actorId,
    required super.actorName,
    required this.title,
    required this.eventId,
    this.headcountId,
  });

  /// The event's name when it was made.
  final String title;
  final String eventId;
  final String? headcountId;

  @override
  bool operator ==(Object other) =>
      other is ChatLineMadeEvent &&
      other.actorId == actorId &&
      other.actorName == actorName &&
      other.title == title &&
      other.eventId == eventId &&
      other.headcountId == headcountId;

  @override
  int get hashCode =>
      Object.hash(actorId, actorName, title, eventId, headcountId);
}
