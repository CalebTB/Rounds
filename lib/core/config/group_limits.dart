import 'package:flutter/foundation.dart';

/// What one group has right now, as the server's `group_limits` gives it to
/// a member (limits-1): whether it has Rounds+, and the limits Rounds+
/// raises. The server checks each limit itself; this is for what the phone
/// shows. The app writes no number of its own.
///
/// A group without Rounds+ has the same numbers `app_config` has, so its
/// screens look as they always did. Nothing here says what Rounds+ would
/// give: a free group is never told what it doesn't have (Caleb, Dec 27,
/// 2026), and the answer's `with_plus` is left unread.
@immutable
class GroupLimits {
  const GroupLimits({
    required this.hasPlus,
    required this.anyEmoji,
    required this.wishLinksMaxCount,
    required this.pollChoicesMaxCount,
    required this.pollMaxDays,
    required this.crewChat,
    required this.eventChat,
  });

  /// The limits in `group_limits`' answer. Throws a [FormatException] or a
  /// [TypeError] for anything else.
  factory GroupLimits.fromJson(Map<String, dynamic> json) => GroupLimits(
    hasPlus: json['has_plus'] as bool,
    anyEmoji: json['any_emoji'] as bool,
    wishLinksMaxCount: (json['wish_links_max_count'] as num).toInt(),
    pollChoicesMaxCount: (json['poll_choices_max_count'] as num).toInt(),
    pollMaxDays: (json['poll_max_days'] as num).toInt(),
    crewChat: CrewChatKeep.fromJson(json['crew_chat'] as Map<String, dynamic>),
    eventChat: EventChatKeep.fromJson(
      json['event_chat'] as Map<String, dynamic>,
    ),
  );

  /// Whether the group has Rounds+, its days of grace included.
  final bool hasPlus;

  /// Whether any one emoji can be a reaction in the group's chats, not
  /// only the six.
  final bool anyEmoji;

  /// The most links the signed-in person's own wishlist takes: the best of
  /// all their groups, since one list serves them all, so every group of
  /// theirs gives the same number.
  final int wishLinksMaxCount;

  /// A chat poll's most choices.
  final int pollChoicesMaxCount;

  /// Find a date's most days.
  final int pollMaxDays;

  /// What the group's crew chat keeps.
  final CrewChatKeep crewChat;

  /// How long the group's events' chats are kept (photos-2).
  final EventChatKeep eventChat;

  @override
  bool operator ==(Object other) =>
      other is GroupLimits &&
      other.hasPlus == hasPlus &&
      other.anyEmoji == anyEmoji &&
      other.wishLinksMaxCount == wishLinksMaxCount &&
      other.pollChoicesMaxCount == pollChoicesMaxCount &&
      other.pollMaxDays == pollMaxDays &&
      other.crewChat == crewChat &&
      other.eventChat == eventChat;

  @override
  int get hashCode => Object.hash(
    hasPlus,
    anyEmoji,
    wishLinksMaxCount,
    pollChoicesMaxCount,
    pollMaxDays,
    crewChat,
    eventChat,
  );

  @override
  String toString() =>
      'GroupLimits(plus: $hasPlus, emoji: $anyEmoji, $wishLinksMaxCount '
      'links, $pollChoicesMaxCount choices, $pollMaxDays days, $crewChat, '
      '$eventChat)';
}

/// What a group's crew chat keeps (limits-1, Builds 6 and 7).
///
/// - A group without Rounds+ keeps a message [keepDays] days, as always.
/// - A group with Rounds+ keeps them all: [isKept], and [keepDays] is null.
/// - A group whose Rounds+ ended has its messages sent at or before
///   [lockedBefore] locked, and deleted at [clearsAt] unless it has Rounds+
///   again by then. Both are null when nothing is locked.
@immutable
class CrewChatKeep {
  const CrewChatKeep({this.keepDays, this.lockedBefore, this.clearsAt});

  /// The `crew_chat` part of `group_limits`' answer.
  factory CrewChatKeep.fromJson(Map<String, dynamic> json) => CrewChatKeep(
    keepDays: (json['keep_days'] as num?)?.toInt(),
    lockedBefore: _moment(json['locked_before']),
    clearsAt: _moment(json['clears_at']),
  );

  /// How many days a message is kept after it was sent, or null while the
  /// group has Rounds+ and they are all kept.
  final int? keepDays;

  /// Messages sent at or before this moment are locked, in UTC; null when
  /// none are.
  final DateTime? lockedBefore;

  /// When the locked messages are deleted, in UTC; null when none are
  /// locked.
  final DateTime? clearsAt;

  /// Whether every message is kept: the group has Rounds+.
  bool get isKept => keepDays == null;

  /// Whether a message sent at [sentAt] is locked.
  bool locks(DateTime sentAt) {
    final before = lockedBefore;
    return before != null && !sentAt.isAfter(before);
  }

  static DateTime? _moment(Object? value) => switch (value) {
    final String at => DateTime.parse(at).toUtc(),
    _ => null,
  };

  @override
  bool operator ==(Object other) =>
      other is CrewChatKeep &&
      other.keepDays == keepDays &&
      other.lockedBefore == lockedBefore &&
      other.clearsAt == clearsAt;

  @override
  int get hashCode => Object.hash(keepDays, lockedBefore, clearsAt);

  @override
  String toString() =>
      'CrewChatKeep(${keepDays ?? 'all'} days, locked before $lockedBefore, '
      'clears $clearsAt)';
}

/// How long the chats of a group's events are kept after the event
/// (photos-2, Part A), as the server's `event_chat_keep_days` counts it.
///
/// - A group that never had Rounds+ keeps each [keepDays] days, and has no
///   [month].
/// - A group with Rounds+ keeps every event's chat the [month].
/// - A group whose Rounds+ ended keeps the month for the events that were
///   over by then ([EventChatMonth.endedBy]), and [keepDays] for the rest.
@immutable
class EventChatKeep {
  const EventChatKeep({required this.keepDays, this.month});

  /// The `event_chat` part of `group_limits`' answer.
  factory EventChatKeep.fromJson(Map<String, dynamic> json) => EventChatKeep(
    keepDays: (json['keep_days'] as num).toInt(),
    month: switch (json['month']) {
      final Map<String, dynamic> month => EventChatMonth.fromJson(month),
      _ => null,
    },
  );

  /// How many days after its event a chat is kept without Rounds+.
  final int keepDays;

  /// The longer time Rounds+ gives, or null for a group that never had it.
  final EventChatMonth? month;

  /// The month if it is the chat's of an event that ended, or ends, at
  /// [endsAt]; null when that chat has [keepDays]. An event with no day
  /// yet hasn't ended.
  EventChatMonth? monthFor(DateTime? endsAt) {
    final month = this.month;
    final endedBy = month?.endedBy;
    if (endedBy == null) return month;
    return endsAt != null && !endsAt.isAfter(endedBy) ? month : null;
  }

  @override
  bool operator ==(Object other) =>
      other is EventChatKeep &&
      other.keepDays == keepDays &&
      other.month == month;

  @override
  int get hashCode => Object.hash(keepDays, month);

  @override
  String toString() => 'EventChatKeep($keepDays days, $month)';
}

/// The longer time a group's Rounds+ keeps an event's chat.
@immutable
class EventChatMonth {
  const EventChatMonth({
    required this.keepDays,
    required this.warnDays,
    this.endedBy,
  });

  factory EventChatMonth.fromJson(Map<String, dynamic> json) => EventChatMonth(
    keepDays: (json['keep_days'] as num).toInt(),
    warnDays: (json['warn_days'] as num).toInt(),
    endedBy: switch (json['ended_by']) {
      final String at => DateTime.parse(at).toUtc(),
      _ => null,
    },
  );

  /// How many days after its event a chat is kept.
  final int keepDays;

  /// How many days before its last one the chat says it clears soon.
  final int warnDays;

  /// Only events over by this moment, in UTC, have it: the group's Rounds+
  /// ended then. Null while the group has Rounds+, when they all do.
  final DateTime? endedBy;

  @override
  bool operator ==(Object other) =>
      other is EventChatMonth &&
      other.keepDays == keepDays &&
      other.warnDays == warnDays &&
      other.endedBy == endedBy;

  @override
  int get hashCode => Object.hash(keepDays, warnDays, endedBy);

  @override
  String toString() =>
      'EventChatMonth($keepDays days, warns $warnDays before, '
      'ended by $endedBy)';
}
