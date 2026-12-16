import 'package:flutter/foundation.dart';

/// One of Rounds' six reactions (chat piece 1, `V2ReactionPack`). The
/// same names as `message_reactions.reaction`, in the hold row's order.
enum ChatReaction {
  like('like'),
  love('love'),
  dislike('dislike'),
  haha('haha'),
  wow('wow'),
  question('question');

  const ChatReaction(this.wireName);

  /// The reaction's name in `message_reactions.reaction`.
  final String wireName;

  /// The reaction [name] stands for, or null for a name this build
  /// doesn't know, which a newer build may send: it is left out, never
  /// failing what holds it.
  static ChatReaction? fromWire(Object? name) {
    for (final reaction in values) {
      if (reaction.wireName == name) return reaction;
    }
    return null;
  }
}

/// One person's reaction to a message, as Who reacted lists it.
typedef ChatReactionBy = ({String userId, ChatReaction reaction});

/// The reactions on one message: each person's one reaction, by their
/// id, oldest first. A blocked person's are never among them, since the
/// server never gives them.
@immutable
class ChatReactions {
  const ChatReactions._(this._byPerson);

  /// [byPerson]'s reactions, in its order.
  factory ChatReactions(Map<String, ChatReaction> byPerson) =>
      byPerson.isEmpty ? none : ChatReactions._(Map.unmodifiable(byPerson));

  /// No reactions.
  static const none = ChatReactions._({});

  final Map<String, ChatReaction> _byPerson;

  /// Each person's reaction, by their id, oldest first.
  Map<String, ChatReaction> get byPerson => _byPerson;

  bool get isEmpty => _byPerson.isEmpty;

  /// [personId]'s reaction, or null for none: the signed-in person's is
  /// the one tinted, and tapping it takes it back.
  ChatReaction? of(String? personId) =>
      personId == null ? null : _byPerson[personId];

  /// How many gave each reaction, in the hold row's order, leaving out
  /// any nobody gave: the badges on the bubble.
  Map<ChatReaction, int> get counts {
    final counts = <ChatReaction, int>{};
    for (final reaction in ChatReaction.values) {
      final count = countOf(reaction);
      if (count > 0) counts[reaction] = count;
    }
    return Map.unmodifiable(counts);
  }

  /// The reactions given, each once, in the order each was first given:
  /// the badges' order under a message and Who reacted's (V2ChatReactions,
  /// Motion 39: a new one goes on the end).
  List<ChatReaction> get givenOrder =>
      List.unmodifiable({for (final reaction in _byPerson.values) reaction});

  /// How many gave [reaction].
  int countOf(ChatReaction reaction) =>
      _byPerson.values.where((given) => given == reaction).length;

  /// These, with [personId]'s reaction made [reaction], or taken back when
  /// null. A new one goes last; a swap keeps its place.
  ChatReactions withReaction(String personId, ChatReaction? reaction) {
    if (reaction == null) {
      if (!_byPerson.containsKey(personId)) return this;
      return ChatReactions({
        for (final MapEntry(:key, :value) in _byPerson.entries)
          if (key != personId) key: value,
      });
    }
    if (_byPerson[personId] == reaction) return this;
    return ChatReactions({..._byPerson, personId: reaction});
  }

  /// Reads what [toJson] wrote: person id to reaction name. Anything else,
  /// or a reaction this build doesn't know, is left out.
  factory ChatReactions.fromJson(Object? json) {
    if (json is! Map) return none;
    return ChatReactions({
      for (final MapEntry(:key, :value) in json.entries)
        if (key is String) key: ?ChatReaction.fromWire(value),
    });
  }

  /// The reactions as JSON, for the copy kept on the phone.
  Map<String, String> toJson() => {
    for (final MapEntry(:key, :value) in _byPerson.entries) key: value.wireName,
  };

  @override
  bool operator ==(Object other) =>
      other is ChatReactions &&
      mapEquals(other._byPerson, _byPerson) &&
      listEquals([...other._byPerson.keys], [..._byPerson.keys]);

  @override
  int get hashCode => Object.hashAll([
    for (final MapEntry(:key, :value) in _byPerson.entries) ...[key, value],
  ]);

  @override
  String toString() => 'ChatReactions($_byPerson)';
}

/// A reaction heard live (`ChatRepository.reactionChanges`): [userId]'s
/// reaction on [messageId] is now [reaction], or was taken back when null.
/// A delete carries no event, so a change may be for a message in another
/// chat: the thread applies only those to messages it holds.
@immutable
class ChatReactionChange {
  const ChatReactionChange({
    required this.messageId,
    required this.userId,
    this.reaction,
  });

  final String messageId;
  final String userId;
  final ChatReaction? reaction;

  @override
  bool operator ==(Object other) =>
      other is ChatReactionChange &&
      other.messageId == messageId &&
      other.userId == userId &&
      other.reaction == reaction;

  @override
  int get hashCode => Object.hash(messageId, userId, reaction);

  @override
  String toString() =>
      'ChatReactionChange($messageId, $userId, ${reaction?.wireName})';
}
