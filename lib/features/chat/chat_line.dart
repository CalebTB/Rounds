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
/// ChatLineCancelled() => …, ChatLineMadeEvent() => …,
/// ChatLineMade() => …, ChatLineBirthdayToday() => …,
/// ChatLineClearing() => … }`.
///
/// From Chat piece 2 a crew chat has a line of its own: a headcount became
/// an event ([ChatLineMadeEvent]). From Chat piece 4 either chat has a line
/// for a plan made from a message ([ChatLineMade]), which the thread places
/// under that message. From Birthday piece 1 a crew chat has a line on
/// someone's birthday ([ChatLineBirthdayToday]). From Limits piece 1 the
/// crew chat of a group whose Rounds+ ended has a line before its older
/// messages are deleted ([ChatLineClearing]).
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
      ChatLineMade(:final made, :final sourceId, :final madeId) => {
        'line': made.lineName,
        'source_id': ?sourceId,
        'made_id': madeId,
      },
      ChatLineBirthdayToday(:final personId, :final personName) => {
        'line': ChatLineBirthdayToday.lineName,
        'person_id': personId,
        'person_name': personName,
      },
      ChatLineClearing(:final clearsAt) => {
        'line': ChatLineClearing.lineName,
        'clears_at': clearsAt.toUtc().toIso8601String(),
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
    if (data['line'] == ChatLineBirthdayToday.lineName) {
      final name = _text(data['person_name']);
      if (name == null) throw const FormatException('A birthday with no name');
      return ChatLineBirthdayToday(
        personId: _text(data['person_id']),
        personName: name,
      );
    }
    if (data['line'] == ChatLineClearing.lineName) {
      return ChatLineClearing(
        clearsAt: DateTime.parse(data['clears_at'] as String).toUtc(),
      );
    }
    final made = ChatMade.fromLine(data['line']);
    if (made != null) {
      return ChatLineMade(
        actorId: actorId,
        actorName: actorName,
        made: made,
        sourceId: _text(data['source_id']),
        madeId: data['made_id'] as String,
      );
    }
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

/// What a plan made from a message is (Chat piece 4): its line's
/// `data.line`, and for all but [bring] the `made_kind` that
/// `mark_made_from_message` takes.
enum ChatMade {
  /// An item on the event's bring list (`bring_from_message`).
  bring('bring_added', null),

  /// A cost split, money-1's (`expense_id` is its [ChatLineMade.madeId]).
  cost('cost_split', 'cost'),

  /// An event (`create_event`).
  event('event_made', 'event'),

  /// A date poll: the event `create_poll` made.
  poll('poll_started', 'poll');

  const ChatMade(this.lineName, this.madeKind);

  /// Its line's `data.line`.
  final String lineName;

  /// Its `made_kind` in `mark_made_from_message`; null for [bring], which
  /// `bring_from_message` writes the line for itself.
  final String? madeKind;

  /// The kind whose [lineName] is [line], or null for none.
  static ChatMade? fromLine(Object? line) {
    for (final made in values) {
      if (made.lineName == line) return made;
    }
    return null;
  }
}

/// A plan made from a message (Chat piece 4, Builds 7): "You added chips
/// to the bring list", "Sam made Leftovers lunch". The server writes
/// `data {line, actor_id, actor_name, source_id, made_id}`: ids only, so
/// nothing about what was made reaches someone who can't see it. The phone
/// reads its name from the thing itself (`made_line_text.dart`), and the
/// thread places the line right under [sourceId]'s message. One made from
/// the crew chat's + has no message, and sits at its own time.
///
/// An `event_made` or `poll_started` line becomes piece 5's card where the
/// reader can see the event (`made_card.dart`).
final class ChatLineMade extends ChatLine {
  const ChatLineMade({
    required super.actorId,
    required super.actorName,
    required this.made,
    required this.sourceId,
    required this.madeId,
  });

  final ChatMade made;

  /// The message it was made from, or null for an event or a date poll
  /// made from the crew chat's + (`mark_made_in_crew_chat`).
  final String? sourceId;

  /// What was made: the bring item's, the cost's or the event's id.
  final String madeId;

  @override
  bool operator ==(Object other) =>
      other is ChatLineMade &&
      other.actorId == actorId &&
      other.actorName == actorName &&
      other.made == made &&
      other.sourceId == sourceId &&
      other.madeId == madeId;

  @override
  int get hashCode => Object.hash(actorId, actorName, made, sourceId, madeId);
}

/// Someone's birthday is today, in a crew chat (Birthday piece 1, Builds
/// 17): "Priya’s birthday is today" (V2BdayCrewChatDay), for everyone in
/// the group, the birthday person too, whether or not anyone signed the
/// card. The server writes it at 9 AM in the birthday person's zone as
/// `data {line: 'birthday_today', person_id, person_name}`, with no
/// actor: nobody made it, so it counts as new for everyone. An older
/// build that doesn't know it leaves it out.
final class ChatLineBirthdayToday extends ChatLine {
  const ChatLineBirthdayToday({
    required this.personId,
    required this.personName,
  }) : super(actorId: null, actorName: null);

  /// Its `data.line`.
  static const lineName = 'birthday_today';

  /// The birthday person, or null when their id wasn't kept.
  final String? personId;

  /// Their first name when the line was written.
  final String personName;

  @override
  bool operator ==(Object other) =>
      other is ChatLineBirthdayToday &&
      other.personId == personId &&
      other.personName == personName;

  @override
  int get hashCode => Object.hash(personId, personName);
}

/// The older messages of a crew chat are about to be deleted (Limits
/// piece 1, Builds 7): "Without Rounds+, messages over a year old are
/// deleted on Thu, Jan 14." (V2CrewChatClearing), in the crew chat of a
/// group whose Rounds+ ended, 14 days before they go. The server writes
/// it as `data {line: 'chat_clearing', clears_at}`, the moment they are
/// deleted, with no actor: nobody made it, so it counts as new for
/// everyone. No other group gets one. It stays after a renewal, which is
/// why its words start "Without Rounds+". An older build that doesn't
/// know it leaves it out.
final class ChatLineClearing extends ChatLine {
  const ChatLineClearing({required this.clearsAt})
    : super(actorId: null, actorName: null);

  /// Its `data.line`.
  static const lineName = 'chat_clearing';

  /// The moment the messages are deleted, in UTC.
  final DateTime clearsAt;

  @override
  bool operator ==(Object other) =>
      other is ChatLineClearing && other.clearsAt == clearsAt;

  @override
  int get hashCode => Object.hash(ChatLineClearing, clearsAt);
}
