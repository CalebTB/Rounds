import '../../core/clock/phone_time_zone.dart';
import '../../core/clock/phone_today.dart';
import 'event_detail.dart';
import 'event_draft.dart';
import 'rsvp_response.dart';

/// The group's events and the answers to them. Only this knows the tables
/// and the server functions behind them.
///
/// Only the group's active members can read an event or its answers; to
/// anyone else it isn't there.
///
/// Signed out, every method throws notFound (`EventsProblem`).
abstract interface class EventsRepository {
  /// The group's events that are still upcoming on this phone (decision 9):
  /// those with a time from the moment [today] began, and those with a day
  /// from [today]'s day on. Each with every answer, and whether Secret Santa
  /// is on.
  ///
  /// In no set order: `upcomingEventsProvider` puts them in the order they
  /// happen on this phone. A group the caller can't see reads as having
  /// none.
  ///
  /// Throws an [EventsFailure]: notFound (signed out) or unreachable.
  Future<List<EventDetail>> upcoming(String groupId, PhoneToday today);

  /// Whether the group has any event at all, past ones included: Home's
  /// steps leave once the first one exists. False for a group the caller
  /// can't see.
  ///
  /// Throws an [EventsFailure]: notFound (signed out) or unreachable.
  Future<bool> hasAnyEvent(String groupId);

  /// One event with every answer.
  ///
  /// Throws an [EventsFailure]: notFound when the caller can't see it (not
  /// in its group, or no such event), or unreachable.
  Future<EventDetail> event(String eventId);

  /// Makes the event in [groupId], with the caller as its host, and with its
  /// Secret Santa row when the switch is on, both or neither. Returns its
  /// id. [zone] turns the draft's day and time into the moment stored.
  ///
  /// [eventId] is the id the phone picked for it (decision 23): sent again,
  /// as a retry after a send that seemed to fail, it names the same event,
  /// and the caller's event in that group comes back unchanged rather than
  /// a second one being made.
  ///
  /// Throws an [EventsFailure]: notAMember, refused, idTaken (another
  /// event has [eventId]: send again with a fresh one), notFound (signed
  /// out) or unreachable.
  Future<String> create(
    String groupId,
    EventDraft draft, {
    required PhoneTimeZone zone,
    required String eventId,
  });

  /// Replaces every field of the event with [draft]'s, the Secret Santa
  /// switch included. Only its host can. [zone] turns the draft's day and
  /// time into the moment stored.
  ///
  /// Throws an [EventsFailure]: notFound (not the host, or no such event
  /// the caller can see), refused or unreachable.
  Future<void> update(
    String eventId,
    EventDraft draft, {
    required PhoneTimeZone zone,
  });

  /// Saves [personId]'s answer to the event, made for the first time or
  /// changed. [personId] is the signed-in person (`currentPersonProvider`):
  /// the server takes an answer from its own person only.
  ///
  /// Throws an [EventsFailure]: notFound (an event the caller can't see,
  /// or someone else's answer) or unreachable.
  Future<void> answer(
    String eventId, {
    required String personId,
    required RsvpResponse response,
  });
}
