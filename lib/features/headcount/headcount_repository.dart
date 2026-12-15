import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../chat/chat_message.dart';
import '../events/event_draft.dart';
import 'headcount.dart';

/// The crew chat's headcounts (Chat piece 2, Builds 11 to 15): asking,
/// reading, answering, closing and making one an event. Every write goes
/// through a server function; the phone writes no table.
///
/// Each call but [toEvent] fails with a `HeadcountFailure`.
abstract interface class HeadcountRepository {
  /// Asks who's free in [groupId]'s crew chat (`ask_headcount`), with
  /// [day] when there is one. [clientId] makes a retried ask return the
  /// same card. Returns the card's message.
  Future<ChatMessage> ask({
    required String groupId,
    required String clientId,
    required String question,
    CalendarDay? day,
  });

  /// The headcount with [headcountId] and every answer the caller can see.
  Future<Headcount> headcount(String headcountId);

  /// Answers In, Maybe or Out, changes the answer, or with null takes it
  /// back (`answer_headcount`).
  Future<void> answer(String headcountId, HeadcountAnswer? answer);

  /// Closes it, for whoever asked (`close_headcount`).
  Future<void> close(String headcountId);

  /// Makes it an event from the New event form's [draft]
  /// (`headcount_to_event`), with the same fields `create_event` takes;
  /// whoever makes it hosts. Returns the event's id. Fails with an
  /// `EventsFailure`, as `EventsRepository.create` does: `alreadyAnEvent`
  /// (RD065) when someone made it first.
  Future<String> toEvent(
    String headcountId,
    EventDraft draft, {
    required PhoneTimeZone zone,
    String? zoneName,
    required String eventId,
    String? circleId,
    bool guestsOn = false,
  });

  /// Fires when a headcount in [groupId]'s crew chat, or an answer to
  /// one, may have changed: read it again.
  Stream<void> changes(String groupId);
}
