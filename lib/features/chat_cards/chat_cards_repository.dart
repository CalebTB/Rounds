import 'chat_card_event.dart';

/// What the chat's cards read (Chat piece 5): Part A's
/// `chat_card_events`, and the changes that mean a card should read it
/// again. Answering and voting go through the event page's own
/// repositories (`EventsRepository.answer`, `PollsRepository.vote`), so
/// the same rules and pushes apply.
abstract interface class ChatCardsRepository {
  /// The events with [eventIds] the caller can see, as their cards show
  /// them, in the order asked, each once. An event the caller can't see
  /// has no row, so its line stays a grey line with no name. At most 50
  /// ids (RD080).
  ///
  /// Throws a `ChatCardsFailure` when it can't be read.
  Future<List<ChatCardEvent>> cardEvents(List<String> eventIds);

  /// A signal each time the card for [eventId] may have changed, from the
  /// moment it is listened to until it is let go: an answer to the event
  /// made or changed, a vote on one of a date poll's days ([optionIds]),
  /// or a line in the event's own chat (it was cancelled, or its day
  /// picked).
  ///
  /// It carries nothing: read the card again. It also fires after a lost
  /// connection comes back, but not as it first starts listening: the
  /// chat's messages have just brought the card, or it was kept (Chat
  /// piece 7). It never fails; with no connection it is quiet.
  Stream<void> changes(String eventId, {List<String> optionIds = const []});
}
