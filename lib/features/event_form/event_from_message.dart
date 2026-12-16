import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_time.dart';

/// What Make an event opens New event with (V2CreateFromChat; Chat piece
/// 4, Builds 5): the message for the banner, and the name, day and time
/// read from it, for the chat's group (and in an event's chat, its
/// circle). Read once, when the form opens; whatever it holds can still be
/// changed.
@immutable
class EventFromMessage {
  const EventFromMessage({
    required this.text,
    required this.groupId,
    this.authorName,
    this.circleId,
    this.name,
    this.day,
    this.time,
  });

  /// The message's words, for the banner.
  final String text;

  /// Its sender's name, or null when it is your own.
  final String? authorName;

  /// The group it is for, and its circle in an event's chat.
  final String groupId;
  final String? circleId;

  /// What the reader found: null for each it didn't.
  final String? name;
  final CalendarDay? day;
  final ClockTime? time;

  @override
  bool operator ==(Object other) =>
      other is EventFromMessage &&
      other.text == text &&
      other.authorName == authorName &&
      other.groupId == groupId &&
      other.circleId == circleId &&
      other.name == name &&
      other.day == day &&
      other.time == time;

  @override
  int get hashCode =>
      Object.hash(text, authorName, groupId, circleId, name, day, time);
}
