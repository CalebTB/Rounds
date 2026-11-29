import 'package:flutter/foundation.dart';

/// The longest event name, place name, address and note the server takes,
/// from `app_config` (`event_title_max_length`, `place_name_max_length`,
/// `address_max_length` and `event_note_max_length`; Sprint 2, decision 16).
///
/// Counted as the server counts them: in code points, as [NameLimits] is.
/// A field's maximum length and the too-long error's number both come from
/// here; the app writes no number of its own.
@immutable
class EventLimits {
  const EventLimits({
    required this.title,
    required this.placeName,
    required this.address,
    required this.note,
  });

  final int title;
  final int placeName;
  final int address;
  final int note;

  @override
  bool operator ==(Object other) =>
      other is EventLimits &&
      other.title == title &&
      other.placeName == placeName &&
      other.address == address &&
      other.note == note;

  @override
  int get hashCode => Object.hash(title, placeName, address, note);

  @override
  String toString() => 'EventLimits($title, $placeName, $address, $note)';
}
