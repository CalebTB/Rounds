import '../../core/clock/phone_time_zone.dart';
import 'event_draft.dart';
import 'event_start.dart';

/// Every field `create_event` and `update_event` take, all of them each
/// time: an update replaces every field, so a cleared time or place is
/// sent as null, and the repeat is always sent, both null for Never.
/// `headcount_to_event` (Chat piece 2) takes the same, so a headcount's
/// event is sent exactly as one from the New event form.
///
/// [zone] turns the draft's day and time into the moment stored, and
/// [zoneName] becomes the event's zone.
Map<String, Object?> eventFields(
  EventDraft draft,
  PhoneTimeZone zone,
  String? zoneName,
) {
  final start = draft.startIn(zone);
  final repeat = draft.repeat;
  return {
    'event_title': draft.title,
    'event_starts_at': switch (start) {
      StartsAt(:final moment) => moment.toIso8601String(),
      StartsOn() => null,
    },
    'event_starts_on': switch (start) {
      StartsOn(:final day) => day.isoDate,
      StartsAt() => null,
    },
    'event_place_name': draft.placeName,
    'event_address': draft.address,
    'event_note': draft.note,
    'secret_santa_on': draft.secretSanta,
    'bring_list_on': draft.bringList,
    'event_time_zone': zoneName,
    'event_repeat_unit': repeat?.unit.wireName,
    'event_repeat_every': repeat?.every,
  };
}
