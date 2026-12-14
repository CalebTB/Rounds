import 'package:flutter/foundation.dart';

/// What a card message in a crew chat holds (Chat piece 2): a headcount,
/// or the event a headcount became. The server writes each as a
/// `group_messages` row with an empty body and the card's ids in `data`
/// (the `headcounts_and_chat_polls` migration), so the phone reads the
/// card itself by its id.
///
/// A screen tells the kinds apart with a switch:
/// `switch (card) { ChatHeadcountCard() => …, ChatEventCard() => … }`.
/// Part E adds the poll's.
@immutable
sealed class ChatCard {
  const ChatCard();

  /// The card in a message of [kind] (`group_messages.kind`) with [data],
  /// or null when it isn't a card's kind, or its ids can't be read: the
  /// thread then shows "Update Rounds to see this" rather than fail.
  static ChatCard? fromData(String kind, Object? data) {
    if (data is! Map<String, dynamic>) return null;
    final headcountId = _id(data['headcount_id']);
    switch (kind) {
      case 'headcount':
        return headcountId == null ? null : ChatHeadcountCard(headcountId);
      case 'event':
        final eventId = _id(data['event_id']);
        return eventId == null
            ? null
            : ChatEventCard(eventId: eventId, headcountId: headcountId);
      default:
        return null;
    }
  }

  /// The card as the `data` [fromData] reads, for the copy kept on the
  /// phone.
  Map<String, Object?> toData();

  static String? _id(Object? id) => id is String && id.isNotEmpty ? id : null;
}

/// A headcount: "Priya asked", the question, In, Maybe and Out
/// (V2HeadcountCard). Its question, day and answers are read by
/// [headcountId] from `headcounts` and `headcount_answers`.
final class ChatHeadcountCard extends ChatCard {
  const ChatHeadcountCard(this.headcountId);

  final String headcountId;

  @override
  Map<String, Object?> toData() => {'headcount_id': headcountId};

  @override
  bool operator ==(Object other) =>
      other is ChatHeadcountCard && other.headcountId == headcountId;

  @override
  int get hashCode => headcountId.hashCode;
}

/// The event a headcount became, with its date tile (V2HeadcountDone).
/// It takes the headcount's place in the thread: the headcount it names
/// ([headcountId]) folds away (Motion 43).
final class ChatEventCard extends ChatCard {
  const ChatEventCard({required this.eventId, this.headcountId});

  final String eventId;

  /// The headcount it was made from, or null when that wasn't kept.
  final String? headcountId;

  @override
  Map<String, Object?> toData() => {
    'event_id': eventId,
    if (headcountId != null) 'headcount_id': headcountId,
  };

  @override
  bool operator ==(Object other) =>
      other is ChatEventCard &&
      other.eventId == eventId &&
      other.headcountId == headcountId;

  @override
  int get hashCode => Object.hash(eventId, headcountId);
}
