import 'package:flutter/foundation.dart';

import '../crew/crew_group.dart';
import '../events/event_detail.dart';
import '../poll/poll_detail.dart';
import '../poll/poll_option.dart';

/// One person down the side of Everyone's answers: an active member of the
/// group, and whether it is the signed-in person, whose row reads "You".
typedef AnswersPerson = ({CrewMember member, bool isYou});

/// Everyone's answers as the grid shows it (MvpPollGrid): the days across
/// the top, the people down the side, each day's total and the best days.
///
/// Only the group's active members are in it, counted and totalled: a
/// leaver's votes stay on the server but aren't shown (Sprint 7, decision
/// 13). The people are you first, then the host, then everyone who has
/// voted on a day, then those who haven't, each in the order they joined
/// (MvpPollGrid's You, Sam, then the rest, with Alex, who hasn't answered,
/// last).
@immutable
class AnswersTable {
  const AnswersTable._({
    required this.poll,
    required this.people,
    required this.totals,
    required this.best,
    required this.answered,
  });

  /// [detail]'s poll as [personId] sees it in [crew]. [detail] must hold a
  /// poll (`EventDetail.poll`).
  factory AnswersTable.of({
    required EventDetail detail,
    required CrewGroup crew,
    required String personId,
  }) {
    final poll = detail.poll!;
    final hostId = detail.event.creatorId;
    final memberIds = [for (final member in crew.members) member.id];
    final you = crew.member(personId);
    final host = hostId == personId ? null : crew.member(hostId);
    final rest = [
      for (final member in crew.members)
        if (member.id != personId && member.id != hostId) member,
    ];
    final people = <AnswersPerson>[
      if (you != null) (member: you, isYou: true),
      if (host != null) (member: host, isYou: false),
      for (final member in rest)
        if (poll.hasAnswered(member.id)) (member: member, isYou: false),
      for (final member in rest)
        if (!poll.hasAnswered(member.id)) (member: member, isYou: false),
    ];
    return AnswersTable._(
      poll: poll,
      people: List.unmodifiable(people),
      totals: {
        for (final option in poll.options)
          option.id: poll.canCount(option.id, memberIds),
      },
      best: poll.bestOptionIds(memberIds),
      answered: poll.answeredCount(memberIds),
    );
  }

  final PollDetail poll;

  /// Down the side, in order.
  final List<AnswersPerson> people;

  /// How many can make each day, by its option id.
  final Map<String, int> totals;

  /// The days most can make, tinted; empty while nobody can make any.
  final Set<String> best;

  /// How many of [people] have voted on at least one day.
  final int answered;

  /// The days across the top, earliest first.
  List<PollOption> get days => poll.options;

  /// [personId]'s vote on [day]: true for Can, false for Can't, null for no
  /// answer yet.
  bool? voteOf(String personId, PollOption day) =>
      poll.voteOf(day.id, personId);

  /// The best days, earliest first.
  List<PollOption> get bestDays => [
    for (final day in days)
      if (best.contains(day.id)) day,
  ];
}
