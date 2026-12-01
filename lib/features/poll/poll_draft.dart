import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_time.dart';

/// What Start a poll sends (MvpPollNew): a name, the days offered, the one
/// time for every day if there is one, where and a note (Sprint 7). It
/// needs a name and at least the fewest days to send; the server turns
/// each day and the time into a moment in the phone's zone.
///
/// The texts are trimmed here, and an optional one left empty is none at
/// all. The days are kept in order, earliest first, each once.
@immutable
class PollDraft {
  PollDraft({
    required String title,
    required Iterable<CalendarDay> days,
    this.time,
    String? note,
    String? placeName,
    String? address,
  }) : title = title.trim(),
       days = List.unmodifiable(days.toSet().toList()..sort()),
       note = _orNull(note),
       placeName = _orNull(placeName),
       address = _orNull(address);

  final String title;

  /// The days offered, earliest first, none twice.
  final List<CalendarDay> days;

  /// The time on the phone's clock for every day, or null for days with no
  /// time.
  final ClockTime? time;
  final String? note;
  final String? placeName;
  final String? address;

  /// Whether Send poll can be tapped: a name, and between [minDays] and
  /// [maxDays] days (`poll_min_days`, `poll_max_days` in `app_config`).
  bool canSend({required int minDays, required int maxDays}) =>
      title.isNotEmpty && days.length >= minDays && days.length <= maxDays;

  static String? _orNull(String? text) {
    final trimmed = text?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  @override
  bool operator ==(Object other) =>
      other is PollDraft &&
      other.title == title &&
      listEquals(other.days, days) &&
      other.time == time &&
      other.note == note &&
      other.placeName == placeName &&
      other.address == address;

  @override
  int get hashCode =>
      Object.hash(title, Object.hashAll(days), time, note, placeName, address);

  @override
  String toString() => 'PollDraft($title, ${days.length} days, $time)';
}
