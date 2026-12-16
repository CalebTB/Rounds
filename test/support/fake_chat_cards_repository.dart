import 'dart:async';

import 'package:rounds/features/chat_cards/chat_card_event.dart';
import 'package:rounds/features/chat_cards/chat_cards_repository.dart';

/// Chat piece 5's card read on a fake, as Part A builds
/// `chat_card_events` (Part G's note): the [events] the caller can see,
/// in the order asked, each once. An event in [unseen], or not in
/// [events], has no row, as for someone outside its circle.
class FakeChatCardsRepository implements ChatCardsRepository {
  FakeChatCardsRepository({Iterable<ChatCardEvent> events = const []})
    : events = {for (final event in events) event.eventId: event};

  /// What the server holds, by event id. A test changes it to stand for a
  /// friend's answer.
  final Map<String, ChatCardEvent> events;

  /// Events the caller can't see.
  final unseen = <String>{};

  /// Every read, in order.
  final reads = <List<String>>[];

  /// When set, each read fails with it.
  Exception? failure;

  @override
  Future<List<ChatCardEvent>> cardEvents(List<String> eventIds) async {
    reads.add(List.unmodifiable(eventIds));
    final fail = failure;
    if (fail != null) throw fail;
    if (eventIds.length > 50) {
      throw ArgumentError.value(eventIds.length, 'eventIds', 'RD080');
    }
    return [
      for (final id in {...eventIds})
        if (!unseen.contains(id) && events[id] != null) events[id]!,
    ];
  }

  final _changed = StreamController<String>.broadcast();

  /// Tells a card listening to [eventId] that it changed, as Realtime does
  /// after a friend answers or votes.
  void announce(String eventId) => _changed.add(eventId);

  @override
  Stream<void> changes(String eventId, {List<String> optionIds = const []}) =>
      _changed.stream.where((id) => id == eventId);
}
