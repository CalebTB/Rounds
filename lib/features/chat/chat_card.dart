import 'package:flutter/foundation.dart';

/// What a card message in a chat holds (Chat piece 2): a headcount, the
/// event a headcount became, or a poll. The server writes each as a
/// `group_messages` row with an empty body and the card's ids in `data`
/// (the `headcounts_and_chat_polls` migration), so the phone reads the
/// card itself by its id. An event chat's poll is a grey line instead
/// (`event_messages` kind `system`, `data.line` `poll`), which
/// `ChatMessage.fromRow` reads as a poll card, and so are the two cards
/// Rounds itself posts there about the event's photos ([ChatPhotoCard],
/// photos-2).
///
/// A screen tells the kinds apart with a switch: `switch (card) {
/// ChatHeadcountCard() => …, ChatEventCard() => …, ChatPollCard() => …,
/// ChatPhotoCard() => … }`.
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
      case 'poll':
        final pollId = _id(data['poll_id']);
        return pollId == null ? null : ChatPollCard(pollId);
      case 'event':
        final eventId = _id(data['event_id']);
        return eventId == null
            ? null
            : ChatEventCard(eventId: eventId, headcountId: headcountId);
      case 'photos':
        return ChatPhotoCard.fromLine(data);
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

/// A poll: "Priya asked", the question, "Pick one" or "Pick any", and its
/// choices (V2PollCard). Its question, choices and votes are read by
/// [pollId] from `chat_polls`, `chat_poll_choices` and `chat_poll_votes`.
final class ChatPollCard extends ChatCard {
  const ChatPollCard(this.pollId);

  final String pollId;

  @override
  Map<String, Object?> toData() => {'poll_id': pollId};

  @override
  bool operator ==(Object other) =>
      other is ChatPollCard && other.pollId == pollId;

  @override
  int get hashCode => pollId.hashCode;
}

/// A card Rounds itself posts in an event's chat about the event's photos,
/// in a group with Rounds+ (photos-2, Part A; `post_photo_asks`): nobody
/// wrote it, and each is posted once per event. The photos aren't in it:
/// the card reads the event's (`eventPhotosProvider`).
sealed class ChatPhotoCard extends ChatCard {
  const ChatPhotoCard();

  /// The card in an `event_messages` system line's [data], or null when
  /// it is another line, or one whose parts can't be read.
  static ChatPhotoCard? fromLine(Map<String, dynamic> data) {
    switch (data['line']) {
      case ChatPhotoAskCard._line:
        final night = data['night'];
        return night is bool ? ChatPhotoAskCard(night: night) : null;
      case ChatPhotoLastCallCard._line:
        final at = data['clears_at'];
        final clearsAt = at is String ? DateTime.tryParse(at) : null;
        return clearsAt == null
            ? null
            : ChatPhotoLastCallCard(clearsAt: clearsAt.toUtc());
      default:
        return null;
    }
  }
}

/// The morning after: "Got photos from last night?" (V2ChatPhotoAsk), and
/// once there are some, how many from whom (V2ChatPhotoCount).
final class ChatPhotoAskCard extends ChatPhotoCard {
  const ChatPhotoAskCard({required this.night});

  static const _line = 'photos_ask';

  /// Whether the event started in the evening, when its photos are "from
  /// last night" and not "from yesterday".
  final bool night;

  @override
  Map<String, Object?> toData() => {'line': _line, 'night': night};

  @override
  bool operator ==(Object other) =>
      other is ChatPhotoAskCard && other.night == night;

  @override
  int get hashCode => Object.hash(_line, night);
}

/// Three days before the chat's last: "This chat clears on Nov 16"
/// (V2ChatClearsSoon).
final class ChatPhotoLastCallCard extends ChatPhotoCard {
  const ChatPhotoLastCallCard({required this.clearsAt});

  static const _line = 'photos_last_call';

  /// The moment the server clears the chat, in UTC.
  final DateTime clearsAt;

  @override
  Map<String, Object?> toData() => {
    'line': _line,
    'clears_at': clearsAt.toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is ChatPhotoLastCallCard && other.clearsAt == clearsAt;

  @override
  int get hashCode => Object.hash(_line, clearsAt);
}
