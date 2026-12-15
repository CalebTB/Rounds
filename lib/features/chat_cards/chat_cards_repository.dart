import 'chat_card_event.dart';

/// What the chat's cards read (Chat piece 5): Part A's
/// `chat_card_events`. Part B builds the Supabase side, its live changes
/// and the cards' controller; answering and voting go through the event
/// page's own repositories, so the same rules and pushes apply.
abstract interface class ChatCardsRepository {
  /// The events with [eventIds] the caller can see, as their cards show
  /// them, in the order asked, each once. An event the caller can't see
  /// has no row, so its line stays a grey line with no name. At most 50
  /// ids (RD080).
  Future<List<ChatCardEvent>> cardEvents(List<String> eventIds);
}
