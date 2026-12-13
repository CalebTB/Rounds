import '../../core/clock/phone_time_zone.dart';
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
  /// The group's events that aren't over at [now]: those whose day hasn't
  /// ended in their own zone (`ends_at`, Sprint 5, decision 8), cancelled
  /// ones included. Each with every answer, and whether Secret Santa is on.
  ///
  /// In no set order: `upcomingEventsProvider` puts them in the order they
  /// happen on this phone. A group the caller can't see reads as having
  /// none.
  ///
  /// Throws an [EventsFailure]: notFound (signed out) or unreachable.
  Future<List<EventDetail>> upcoming(String groupId, DateTime now);

  /// The group's events that are over at [now]: those whose day has ended
  /// in their own zone (`ends_at` at or before [now], decision 8),
  /// cancelled ones included, each with every answer. The [limit] most
  /// recently ended, newest first; anything older isn't read.
  ///
  /// `pastEventsProvider` puts them in the order they happened on this
  /// phone, newest first. A group the caller can't see reads as having
  /// none.
  ///
  /// Throws an [EventsFailure]: notFound (signed out) or unreachable.
  Future<List<EventDetail>> past(
    String groupId,
    DateTime now, {
    required int limit,
  });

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
  /// id. [zone] turns the draft's day and time into the moment stored, and
  /// [zoneName] is that zone's IANA name, which the server ends the day and
  /// keeps a repeat's clock time in (UTC when null).
  ///
  /// [eventId] is the id the phone picked for it (decision 23): sent again,
  /// as a retry after a send that seemed to fail, it names the same event,
  /// and the caller's event in that group comes back unchanged rather than
  /// a second one being made.
  ///
  /// [circleId] makes it for one of the caller's circles in the group
  /// (Sprint 16.5): only its people see it. Null is the whole group.
  ///
  /// [guestsOn] makes it take guests from a link as well (Sprint 17): the
  /// group plus guests. A null [groupId] makes a one-off, an event with no
  /// group, which always takes guests. Either way its first link is made
  /// with it.
  ///
  /// Throws an [EventsFailure]: notAMember, refused, idTaken (another
  /// event has [eventId]: send again with a fresh one), notFound (signed
  /// out, or a circle the caller isn't in) or unreachable.
  Future<String> create(
    String? groupId,
    EventDraft draft, {
    required PhoneTimeZone zone,
    String? zoneName,
    required String eventId,
    String? circleId,
    bool guestsOn = false,
  });

  /// Replaces every field of the event with [draft]'s, the repeat and the
  /// Secret Santa switch included: a draft with no repeat makes it Never.
  /// Only its host can. [zone] turns the draft's day and time into the
  /// moment stored, and [zoneName] becomes the event's zone (null keeps
  /// the one it has).
  ///
  /// Throws an [EventsFailure]: notFound (not the host, or no such event
  /// the caller can see), cancelled (RD015), alreadyDrawn (Secret Santa
  /// turned off after the draw), refused or unreachable.
  Future<void> update(
    String eventId,
    EventDraft draft, {
    required PhoneTimeZone zone,
    String? zoneName,
  });

  /// Cancels the event: it stays, marked cancelled, and can't be answered
  /// or changed. Only its host can. Cancelling one already cancelled
  /// succeeds and changes nothing.
  ///
  /// Throws an [EventsFailure]: notFound (not the host, or no such event
  /// the caller can see), alreadyDrawn (its Secret Santa names are drawn,
  /// decision 3) or unreachable.
  Future<void> cancel(String eventId);

  /// Saves [personId]'s answer to the event, made for the first time or
  /// changed. [personId] is the signed-in person (`currentPersonProvider`):
  /// the server takes an answer from its own person only.
  ///
  /// [guests] is how many guests they bring (`rsvps.plus_ones`), saved with
  /// the answer in the same write; null leaves the number as it is. The
  /// server sets it to 0 for any answer but going.
  ///
  /// Throws an [EventsFailure]: notFound (an event the caller can't see,
  /// or someone else's answer), cancelled (RD015), refused (guests under 0
  /// or over `plus_ones_max`, 23514) or unreachable.
  Future<void> answer(
    String eventId, {
    required String personId,
    required RsvpResponse response,
    int? guests,
  });

  /// A signal each time an answer to the event is made or changed, by
  /// anyone, from the moment it is listened to until it is let go: what
  /// the event page and the guest list read again on (Sprint 5, "Counts on
  /// Who's coming update live").
  ///
  /// It carries nothing: read the event again rather than trust the
  /// change alone. It also fires once it is listening, and again when it
  /// comes back after a lost connection, since an answer may have changed
  /// in between. It never
  /// fails: with no connection it is simply quiet, and a pull down still
  /// refreshes. Only the event's group's active members hear anything.
  Stream<void> answerChanges(String eventId);

  /// The same as [answerChanges], for an answer to any of the group's
  /// events: what the Events tab reads its cards again on.
  Stream<void> groupAnswerChanges(String groupId);
}
