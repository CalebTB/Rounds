import 'package:flutter/foundation.dart';

import 'santa_answer.dart';
import 'santa_match.dart';
import 'santa_pair.dart';
import 'wish_list.dart';

/// One event's Secret Santa as the signed-in person can read it: what the
/// Secret Santa screen shows in each of its states.
///
/// Built for one person ([personId]): only the host has [pairs], only after
/// the draw is there a [match], and [myWish] is their own list.
@immutable
class SantaDetail {
  const SantaDetail({
    required this.eventId,
    required this.groupId,
    required this.hostId,
    required this.personId,
    required this.members,
    required this.answers,
    this.budgetCents,
    this.drawnAt,
    this.pairs = const [],
    this.myWish = WishList.empty,
    this.match,
  });

  final String eventId;

  /// The event's group, or null on a one-off (Sprint 17), whose people
  /// with accounts are [members].
  final String? groupId;

  /// The event's host: the only one who sets it up and draws.
  final String hostId;

  /// Whom this was read for: the signed-in person.
  final String personId;

  /// The group's active members' ids, in the order they joined.
  final List<String> members;

  /// Each active member's answer by their id, in the order they were last
  /// given, earliest first. Someone with no answer has no entry. Someone
  /// who answered and then left the group isn't here: the draw leaves
  /// them out too.
  final Map<String, SantaAnswer> answers;

  /// The gift limit in cents, whole dollars only, or null for none
  /// (decision 2).
  final int? budgetCents;

  /// When names were drawn, or null before the draw.
  final DateTime? drawnAt;

  /// The pairs who can't draw each other. Only the host can read them, so
  /// for anyone else this is empty.
  final List<SantaPair> pairs;

  /// The signed-in person's own wish list, empty until they write one.
  final WishList myWish;

  /// Whom the signed-in person gives to, after the draw. Null before it,
  /// and for someone who wasn't in it.
  final SantaMatch? match;

  bool get isDrawn => drawnAt != null;

  bool get isHost => personId == hostId;

  /// The gift limit in whole dollars, or null for none.
  int? get budgetDollars => budgetCents == null ? null : budgetCents! ~/ 100;

  /// The signed-in person's own answer, or null before they answer.
  SantaAnswer? get myAnswer => answers[personId];

  /// Who said "I'm in", in the order they answered.
  List<String> get joinedIds => _answering(SantaAnswer.joined);

  /// Who said "Not this year", in the order they answered.
  List<String> get notThisYearIds => _answering(SantaAnswer.notThisYear);

  /// The active members who haven't answered, in the order they joined.
  List<String> get unansweredIds => [
    for (final id in members)
      if (!answers.containsKey(id)) id,
  ];

  /// A copy with [personId]'s answer as [answer], or none for null: what
  /// the screen shows while an answer saves.
  SantaDetail withAnswer(SantaAnswer? answer) {
    final next = Map.of(answers)..remove(personId);
    if (answer != null) next[personId] = answer;
    return _copy(answers: next);
  }

  List<String> _answering(SantaAnswer answer) => [
    for (final entry in answers.entries)
      if (entry.value == answer) entry.key,
  ];

  SantaDetail _copy({Map<String, SantaAnswer>? answers}) => SantaDetail(
    eventId: eventId,
    groupId: groupId,
    hostId: hostId,
    personId: personId,
    members: members,
    answers: answers ?? this.answers,
    budgetCents: budgetCents,
    drawnAt: drawnAt,
    pairs: pairs,
    myWish: myWish,
    match: match,
  );

  @override
  bool operator ==(Object other) =>
      other is SantaDetail &&
      other.eventId == eventId &&
      other.groupId == groupId &&
      other.hostId == hostId &&
      other.personId == personId &&
      listEquals(other.members, members) &&
      mapEquals(other.answers, answers) &&
      listEquals(other.answers.keys.toList(), answers.keys.toList()) &&
      other.budgetCents == budgetCents &&
      other.drawnAt == drawnAt &&
      setEquals(other.pairs.toSet(), pairs.toSet()) &&
      other.myWish == myWish &&
      other.match == match;

  @override
  int get hashCode => Object.hash(
    eventId,
    personId,
    Object.hashAll(members),
    Object.hashAll([
      for (final entry in answers.entries) Object.hash(entry.key, entry.value),
    ]),
    budgetCents,
    drawnAt,
    Object.hashAllUnordered(pairs),
    myWish,
    match,
  );

  @override
  String toString() =>
      'SantaDetail($eventId for $personId, ${answers.length} answers, '
      '${isDrawn ? 'drawn' : 'not drawn'})';
}
