import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_time.dart';

/// What Start a date poll opens Find a date with (V2PollFromChat; Chat
/// piece 4, Builds 6): the message for the banner, and the name, days and
/// time read from it, for the chat's group. Read once, when the form
/// opens; whatever it holds can still be changed.
@immutable
class PollFromMessage {
  const PollFromMessage({
    required this.text,
    required this.groupId,
    this.authorName,
    this.name,
    this.days = const [],
    this.time,
  });

  /// The message's words, for the banner.
  final String text;

  /// Its sender's name, or null when it is your own.
  final String? authorName;

  /// The group the poll goes to.
  final String groupId;

  /// What the reader found: no name, no days or no time when it didn't.
  final String? name;
  final List<CalendarDay> days;
  final ClockTime? time;

  @override
  bool operator ==(Object other) =>
      other is PollFromMessage &&
      other.text == text &&
      other.authorName == authorName &&
      other.groupId == groupId &&
      other.name == name &&
      listEquals(other.days, days) &&
      other.time == time;

  @override
  int get hashCode =>
      Object.hash(text, authorName, groupId, name, Object.hashAll(days), time);
}
