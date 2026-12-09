import 'event_person.dart';
import 'one_off.dart';

/// The signed-in person's one-offs and the people on an event (Sprint 17).
/// Only this knows the server functions behind them.
///
/// Every method throws a `OneOffsFailure`.
abstract interface class OneOffsRepository {
  /// The one-offs in their selector, by title (`my_one_offs()`): those they
  /// host and haven't left, and the events they are a claimed guest on.
  Future<List<OneOff>> myOneOffs();

  /// The event's live link code, made now when it has none
  /// (`event_link`). Host only: notHost, guestsOff.
  Future<String> eventLink(String eventId);

  /// Ends the event's live link and returns a new code
  /// (`replace_event_link`). Host only: notHost, guestsOff.
  Future<String> replaceEventLink(String eventId);

  /// Mutes or unmutes the one-off's pushes for them (`set_event_muted`):
  /// notAGuest for a group event they are a member on.
  Future<void> setMuted(String eventId, bool muted);

  /// Leaves the one-off (`leave_event`): a guest at any time, its host
  /// only once it is over (notOver).
  Future<void> leave(String eventId);

  /// Everyone on the event (`event_people`): the host first, then members
  /// who answered, then guests, each by name.
  Future<List<EventPerson>> eventPeople(String eventId);
}
