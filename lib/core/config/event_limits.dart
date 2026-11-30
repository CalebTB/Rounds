import 'package:flutter/foundation.dart';

/// The longest event name, place name, address and note the server takes,
/// from `app_config` (`event_title_max_length`, `place_name_max_length`,
/// `address_max_length` and `event_note_max_length`; Sprint 2, decision 16),
/// and the most a repeat's Every stepper and a reply's guests go up to
/// (`repeat_every_max` and `plus_ones_max`, Sprint 5).
///
/// Texts are counted as the server counts them: in code points, as
/// [NameLimits] is.
/// A field's maximum length and the too-long error's number both come from
/// here; the app writes no number of its own.
@immutable
class EventLimits {
  const EventLimits({
    required this.title,
    required this.placeName,
    required this.address,
    required this.note,
    required this.repeatEveryMax,
    required this.plusOnesMax,
  });

  final int title;
  final int placeName;
  final int address;
  final int note;

  /// The largest "Every" a Custom repeat takes: every 12 weeks, say.
  final int repeatEveryMax;

  /// The most guests one reply can bring.
  final int plusOnesMax;

  @override
  bool operator ==(Object other) =>
      other is EventLimits &&
      other.title == title &&
      other.placeName == placeName &&
      other.address == address &&
      other.note == note &&
      other.repeatEveryMax == repeatEveryMax &&
      other.plusOnesMax == plusOnesMax;

  @override
  int get hashCode =>
      Object.hash(title, placeName, address, note, repeatEveryMax, plusOnesMax);

  @override
  String toString() =>
      'EventLimits($title, $placeName, $address, $note, '
      'every $repeatEveryMax, guests $plusOnesMax)';
}
