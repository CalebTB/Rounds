import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';

/// An answer to a headcount (`headcount_answers.answer`): In, Maybe or
/// Out.
enum HeadcountAnswer {
  /// In: "I'm free". The In people are marked Going when it becomes an
  /// event.
  yes('in'),
  maybe('maybe'),

  /// Out.
  no('out');

  const HeadcountAnswer(this.wireName);

  /// The answer's name in `headcount_answers.answer`.
  final String wireName;

  /// The answer [name] stands for, or null for any other.
  static HeadcountAnswer? fromWire(Object? name) {
    for (final answer in values) {
      if (answer.wireName == name) return answer;
    }
    return null;
  }
}

/// A headcount in a crew chat (Chat piece 2, Builds 11 and 12): who asked,
/// the question, an optional day, and everyone's answers the reader can
/// see. The server leaves out the answers of anyone the reader blocked.
///
/// It stays open until whoever asked closes it, or it is made an event,
/// which closes it too ([eventId]).
@immutable
class Headcount {
  const Headcount({
    required this.id,
    required this.messageId,
    required this.groupId,
    required this.askerId,
    required this.question,
    this.day,
    this.closedAt,
    this.eventId,
    this.answers = const {},
  });

  final String id;

  /// Its card's message in the crew chat.
  final String messageId;
  final String groupId;
  final String askerId;
  final String question;

  /// The day it asks about, or null when it asks about none.
  final CalendarDay? day;

  /// When it was closed, or null while it is open.
  final DateTime? closedAt;

  /// The event it became, or null.
  final String? eventId;

  /// Each person's answer by their id, oldest answer first.
  final Map<String, HeadcountAnswer> answers;

  /// Whether it takes no more answers: closed, or made an event.
  bool get isClosed => closedAt != null || eventId != null;

  /// Who answered [answer], oldest first.
  List<String> idsOf(HeadcountAnswer answer) => [
    for (final entry in answers.entries)
      if (entry.value == answer) entry.key,
  ];

  /// How many answered [answer].
  int countOf(HeadcountAnswer answer) => idsOf(answer).length;

  /// [personId]'s answer, or null.
  HeadcountAnswer? answerOf(String? personId) =>
      personId == null ? null : answers[personId];

  /// The same headcount with [personId]'s answer changed to [answer], or
  /// taken back with null. A changed answer moves to the end, as the
  /// server orders answers by when they last changed.
  Headcount withAnswer(String personId, HeadcountAnswer? answer) => _with(
    answers: {
      for (final entry in answers.entries)
        if (entry.key != personId) entry.key: entry.value,
      personId: ?answer,
    },
  );

  /// The same headcount, closed at [at].
  Headcount closed(DateTime at) => _with(closedAt: at);

  Headcount _with({
    Map<String, HeadcountAnswer>? answers,
    DateTime? closedAt,
  }) => Headcount(
    id: id,
    messageId: messageId,
    groupId: groupId,
    askerId: askerId,
    question: question,
    day: day,
    closedAt: closedAt ?? this.closedAt,
    eventId: eventId,
    answers: Map.unmodifiable(answers ?? this.answers),
  );

  /// Reads a `headcounts` row and its `headcount_answers` rows (`user_id`
  /// and `answer`, oldest change first), as PostgREST returns them. An
  /// answer it can't read is left out.
  ///
  /// Throws a [TypeError] or [FormatException] for a row without its ids
  /// or question.
  factory Headcount.fromRows(
    Map<String, dynamic> row,
    List<Map<String, dynamic>> answerRows,
  ) {
    final day = row['day'];
    final closedAt = row['closed_at'];
    return Headcount(
      id: row['id'] as String,
      messageId: row['message_id'] as String,
      groupId: row['group_id'] as String,
      askerId: row['asker_id'] as String,
      question: row['question'] as String,
      day: day is String ? CalendarDay.parse(day) : null,
      closedAt: closedAt is String ? DateTime.parse(closedAt).toUtc() : null,
      eventId: row['event_id'] as String?,
      answers: Map.unmodifiable({
        for (final answer in answerRows)
          if ((answer['user_id'], HeadcountAnswer.fromWire(answer['answer']))
              case (final String personId, final HeadcountAnswer picked))
            personId: picked,
      }),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Headcount &&
      other.id == id &&
      other.messageId == messageId &&
      other.groupId == groupId &&
      other.askerId == askerId &&
      other.question == question &&
      other.day == day &&
      other.closedAt == closedAt &&
      other.eventId == eventId &&
      mapEquals(other.answers, answers) &&
      listEquals(other.answers.keys.toList(), answers.keys.toList());

  @override
  int get hashCode => Object.hash(
    id,
    messageId,
    groupId,
    askerId,
    question,
    day,
    closedAt,
    eventId,
    Object.hashAll(answers.entries.map((e) => Object.hash(e.key, e.value))),
  );

  @override
  String toString() => 'Headcount($id, $question)';
}
