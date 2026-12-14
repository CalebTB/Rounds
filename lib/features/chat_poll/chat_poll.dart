import 'package:flutter/foundation.dart';

/// One of a chat poll's choices (`chat_poll_choices`): its id and label.
@immutable
class ChatPollChoice {
  const ChatPollChoice({required this.id, required this.label});

  final String id;
  final String label;

  @override
  bool operator ==(Object other) =>
      other is ChatPollChoice && other.id == id && other.label == label;

  @override
  int get hashCode => Object.hash(id, label);
}

/// A poll in a chat (Chat piece 2, Builds 16 to 18): who asked, the
/// question, its 2 to 6 choices in order, whether people can pick more
/// than one ([many]), and every vote the reader can see. The server leaves
/// out the votes of anyone the reader blocked.
///
/// It takes votes until whoever asked closes it.
@immutable
class ChatPoll {
  const ChatPoll({
    required this.id,
    required this.askerId,
    required this.question,
    required this.choices,
    this.many = false,
    this.closedAt,
    this.votes = const {},
  });

  final String id;
  final String askerId;
  final String question;

  /// In their order on the card.
  final List<ChatPollChoice> choices;

  /// "Pick any": people can pick more than one. False: "Pick one".
  final bool many;

  /// When it was closed, or null while it takes votes.
  final DateTime? closedAt;

  /// Who picked each choice, by the choice's id, oldest vote first. A
  /// choice nobody picked has no entry.
  final Map<String, List<String>> votes;

  bool get isClosed => closedAt != null;

  /// Who picked [choiceId], oldest first.
  List<String> idsOf(String choiceId) => votes[choiceId] ?? const [];

  /// How many picked [choiceId].
  int countOf(String choiceId) => idsOf(choiceId).length;

  /// Every vote, a person once for each choice they picked.
  int get voteCount =>
      votes.values.fold(0, (count, voters) => count + voters.length);

  /// How many people voted.
  int get voterCount => {for (final voters in votes.values) ...voters}.length;

  /// The choices [personId] picked.
  Set<String> picksOf(String? personId) => {
    if (personId != null)
      for (final MapEntry(key: choiceId, value: voters) in votes.entries)
        if (voters.contains(personId)) choiceId,
  };

  /// The choices with the most votes, in their order: one when it won,
  /// more when they tied, none when nobody voted.
  List<ChatPollChoice> get leaders {
    final most = choices.fold(
      0,
      (most, choice) => countOf(choice.id) > most ? countOf(choice.id) : most,
    );
    if (most == 0) return const [];
    return [
      for (final choice in choices)
        if (countOf(choice.id) == most) choice,
    ];
  }

  /// The same poll after [personId] tapped [choiceId]: a pick taken back
  /// when it was theirs, or else added; in a one-pick poll it moves their
  /// vote there from any other.
  ChatPoll withTap(String personId, String choiceId) {
    final picks = picksOf(personId);
    if (picks.contains(choiceId)) {
      return withPicks(personId, picks..remove(choiceId));
    }
    return withPicks(personId, many ? (picks..add(choiceId)) : {choiceId});
  }

  /// The same poll with [personId]'s picks exactly [picks]. A new pick
  /// goes last on its choice, as the server orders votes by when they
  /// came.
  ChatPoll withPicks(String personId, Set<String> picks) {
    final was = picksOf(personId);
    final votes = <String, List<String>>{};
    for (final choice in choices) {
      final picked = picks.contains(choice.id);
      final voters = [
        for (final id in idsOf(choice.id))
          if (id != personId || picked) id,
        if (picked && !was.contains(choice.id)) personId,
      ];
      if (voters.isNotEmpty) votes[choice.id] = List.unmodifiable(voters);
    }
    return _with(votes: votes);
  }

  /// The same poll, closed at [at].
  ChatPoll closed(DateTime at) => _with(closedAt: at);

  ChatPoll _with({Map<String, List<String>>? votes, DateTime? closedAt}) =>
      ChatPoll(
        id: id,
        askerId: askerId,
        question: question,
        choices: choices,
        many: many,
        closedAt: closedAt ?? this.closedAt,
        votes: Map.unmodifiable(votes ?? this.votes),
      );

  /// Reads a `chat_polls` row, its `chat_poll_choices` rows (`id` and
  /// `label`, in order) and its `chat_poll_votes` rows (`choice_id` and
  /// `user_id`, oldest first), as PostgREST returns them. A vote it can't
  /// read, or for a choice it doesn't have, is left out.
  ///
  /// Throws a [TypeError] or [FormatException] for a row without its ids,
  /// question or labels.
  factory ChatPoll.fromRows(
    Map<String, dynamic> row,
    List<Map<String, dynamic>> choiceRows,
    List<Map<String, dynamic>> voteRows,
  ) {
    final choices = [
      for (final choice in choiceRows)
        ChatPollChoice(
          id: choice['id'] as String,
          label: choice['label'] as String,
        ),
    ];
    final ids = {for (final choice in choices) choice.id};
    final votes = <String, List<String>>{};
    for (final vote in voteRows) {
      if ((vote['choice_id'], vote['user_id']) case (
        final String choiceId,
        final String personId,
      ) when ids.contains(choiceId)) {
        (votes[choiceId] ??= []).add(personId);
      }
    }
    final closedAt = row['closed_at'];
    return ChatPoll(
      id: row['id'] as String,
      askerId: row['asker_id'] as String,
      question: row['question'] as String,
      choices: List.unmodifiable(choices),
      many: row['many'] as bool? ?? false,
      closedAt: closedAt is String ? DateTime.parse(closedAt).toUtc() : null,
      votes: Map.unmodifiable({
        for (final entry in votes.entries)
          entry.key: List<String>.unmodifiable(entry.value),
      }),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ChatPoll &&
      other.id == id &&
      other.askerId == askerId &&
      other.question == question &&
      other.many == many &&
      other.closedAt == closedAt &&
      listEquals(other.choices, choices) &&
      other.votes.length == votes.length &&
      votes.entries.every(
        (entry) => listEquals(other.votes[entry.key], entry.value),
      );

  @override
  int get hashCode => Object.hash(
    id,
    askerId,
    question,
    many,
    closedAt,
    Object.hashAll(choices),
    Object.hashAll(
      votes.entries.map((e) => Object.hash(e.key, Object.hashAll(e.value))),
    ),
  );

  @override
  String toString() => 'ChatPoll($id, $question)';
}
