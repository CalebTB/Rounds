import 'package:flutter/foundation.dart';

import 'event.dart';

/// What Do it again carries from a past event into Create event
/// (MvpEventPast; Sprint 5, decision 11): its name, place, address and
/// note. The day and the time are picked fresh.
///
/// Repeats starts at Never and the Secret Santa switch off: an event that
/// repeated still has its series going on its own (decision 1), so
/// copying the repeat would start a second one beside it; and Secret
/// Santa is never copied (decision 1).
@immutable
class EventCopy {
  const EventCopy({
    required this.title,
    this.placeName,
    this.address,
    this.note,
  });

  factory EventCopy.of(Event event) => EventCopy(
    title: event.title,
    placeName: event.placeName,
    address: event.address,
    note: event.note,
  );

  final String title;
  final String? placeName;
  final String? address;
  final String? note;

  @override
  bool operator ==(Object other) =>
      other is EventCopy &&
      other.title == title &&
      other.placeName == placeName &&
      other.address == address &&
      other.note == note;

  @override
  int get hashCode => Object.hash(title, placeName, address, note);

  @override
  String toString() => 'EventCopy($title)';
}
