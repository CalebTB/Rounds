import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_time.dart';
import '../../core/clock/phone_time_zone.dart';
import 'event.dart';
import 'event_repeat.dart';
import 'event_start.dart';

/// What Create event and Edit event send: the name, the day, the time if
/// there is one, how often it repeats, the cost per person, where, the
/// note and the Secret Santa switch. It needs a name and a day to send.
///
/// The day and time are as the phone's clock reads them; [startIn] turns
/// them into what is stored. The texts are trimmed here, and an optional
/// one left empty is none at all.
@immutable
class EventDraft {
  EventDraft({
    required String title,
    required this.day,
    this.time,
    this.repeat,
    String? note,
    String? placeName,
    String? address,
    this.secretSanta = false,
    this.bringList = false,
    int? costPerHeadCents,
  }) : costPerHeadCents = costPerHeadCents == 0 ? null : costPerHeadCents,
       title = title.trim(),
       note = _orNull(note),
       placeName = _orNull(placeName),
       address = _orNull(address);

  /// [event] as Edit event opens it: its moment as the day and time on this
  /// phone's clock, so a host away from home edits in the zone they are in.
  factory EventDraft.fromEvent(Event event, PhoneTimeZone zone) => EventDraft(
    title: event.title,
    day: event.datedStart.dayIn(zone),
    time: event.datedStart.timeIn(zone),
    repeat: event.repeat,
    note: event.note,
    placeName: event.placeName,
    address: event.address,
    secretSanta: event.secretSanta,
    bringList: event.bringListOn,
    costPerHeadCents: event.costPerHeadCents,
  );

  final String title;
  final CalendarDay day;

  /// The start on the phone's clock, or null for a day with no time. A time
  /// once set can be cleared (decision 10).
  final ClockTime? time;

  /// How often it repeats, or null for Never. An edit always sends it:
  /// the server replaces every field, so one left out would be Never.
  final EventRepeat? repeat;
  final String? note;
  final String? placeName;
  final String? address;
  final bool secretSanta;

  /// Whether the Bring list switch is on (`bring_list_on`).
  final bool bringList;

  /// The host's estimate per person in whole cents, or null for none
  /// (money-1); 0 is none too.
  final int? costPerHeadCents;

  /// What is stored: with a time, the exact moment the phone's clock reads
  /// [time] on [day] in [zone] (`starts_at`); without one, [day] itself
  /// (`starts_on`).
  EventStart startIn(PhoneTimeZone zone) {
    final at = time;
    return at == null ? StartsOn(day) : StartsAt(zone.momentAt(day, at));
  }

  static String? _orNull(String? text) {
    final trimmed = text?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  @override
  bool operator ==(Object other) =>
      other is EventDraft &&
      other.title == title &&
      other.day == day &&
      other.time == time &&
      other.repeat == repeat &&
      other.note == note &&
      other.placeName == placeName &&
      other.address == address &&
      other.secretSanta == secretSanta &&
      other.bringList == bringList &&
      other.costPerHeadCents == costPerHeadCents;

  @override
  int get hashCode => Object.hash(
    title,
    day,
    time,
    repeat,
    note,
    placeName,
    address,
    secretSanta,
    bringList,
    costPerHeadCents,
  );

  @override
  String toString() => 'EventDraft($title, $day, $time)';
}
