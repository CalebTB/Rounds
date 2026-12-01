import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/clock/phone_today.dart';
import '../crew/crew_group.dart';
import '../events/event.dart';
import 'poll_detail.dart';
import 'poll_option.dart';

/// One day a poll offers, as the signed-in person sees it on this phone.
@immutable
class PollDayView {
  const PollDayView({
    required this.option,
    required this.day,
    required this.canCount,
    required this.myVote,
    required this.stillToCome,
    required this.mostCan,
  });

  final PollOption option;

  /// Its day on this phone's calendar (Sprint 7, decision 4).
  final CalendarDay day;

  /// How many of the group's active members said Can, your vote showing
  /// now included (decision 2).
  final int canCount;

  /// Your vote showing now: true for Can, false for Can't, null for none.
  final bool? myVote;

  /// Whether the day isn't over on this phone: only such a day can be
  /// picked (Caleb's decision 4; decision 5).
  final bool stillToCome;

  /// Whether it is among the days the most can make so far, with at least
  /// one who can (`PollDetail.bestOptionIds`): the host's mint rows.
  final bool mostCan;

  @override
  bool operator ==(Object other) =>
      other is PollDayView &&
      other.option == option &&
      other.day == day &&
      other.canCount == canCount &&
      other.myVote == myVote &&
      other.stillToCome == stillToCome &&
      other.mostCan == mostCan;

  @override
  int get hashCode =>
      Object.hash(option, day, canCount, myVote, stillToCome, mostCan);
}

/// A member who hasn't voted on any day, for the host's Nudge rows
/// (MvpPollHost), and how many days ago on this phone's calendar they
/// were asked: from when the poll was sent, or from when they joined if
/// that was later (Caleb's decision 5).
typedef PollUnanswered = ({CrewMember member, int askedDaysAgo});

/// A date poll's part of its event page, as the signed-in person sees it
/// (MvpPoll, MvpPollHost): its days earliest first and ranked, the counts
/// over the group's active members, and who hasn't answered.
///
/// [picked] are your votes showing now in place of the saved ones: the
/// ones just tapped, while they save (Motion 5). Leavers' votes aren't
/// counted (decision 2).
@immutable
class PollView {
  const PollView({
    required this.event,
    required this.hosting,
    required this.host,
    required this.days,
    required this.ranked,
    required this.memberCount,
    required this.answeredCount,
    required this.unanswered,
    required this.goingIds,
  });

  /// [poll], the poll of [event], as [personId] among [crew]'s active
  /// members sees it on [zone]'s calendar, [today] being today there.
  factory PollView.of({
    required Event event,
    required PollDetail poll,
    required CrewGroup crew,
    required String personId,
    required Map<String, bool> picked,
    required PhoneTimeZone zone,
    required PhoneToday today,
  }) {
    final shown = _withPicked(poll, personId, picked);
    final members = [for (final member in crew.members) member.id];
    final best = shown.bestOptionIds(members);
    PollDayView dayOf(PollOption option) {
      final day = option.start.dayIn(zone);
      return PollDayView(
        option: option,
        day: day,
        canCount: shown.canCount(option.id, members),
        myVote: shown.voteOf(option.id, personId),
        stillToCome: !day.isBefore(today.day),
        mostCan: best.contains(option.id),
      );
    }

    final days = {for (final option in shown.options) option.id: dayOf(option)};
    return PollView(
      event: event,
      hosting: event.isHostedBy(personId),
      host: crew.member(event.creatorId),
      days: [for (final option in shown.options) days[option.id]!],
      ranked: [for (final option in shown.ranked(members)) days[option.id]!],
      memberCount: members.length,
      answeredCount: shown.answeredCount(members),
      unanswered: [
        for (final member in crew.members)
          if (member.id != personId &&
              member.id != event.creatorId &&
              !shown.hasAnswered(member.id))
            (
              member: member,
              askedDaysAgo: _daysSince(
                member.joinedAt.isAfter(event.createdAt)
                    ? member.joinedAt
                    : event.createdAt,
                today.day,
                zone,
              ),
            ),
      ],
      goingIds: {
        for (final option in shown.options)
          option.id: {
            for (final id in members)
              if (id == event.creatorId ||
                  (shown.voteOf(option.id, id) ?? false))
                id,
          },
      },
    );
  }

  final Event event;

  /// Whether the signed-in person sent it: they see Pick and Nudge
  /// (Done when: "Only the host sees Pick and Nudge").
  final bool hosting;

  /// Who sent it, while still in the group; null once they left.
  final CrewMember? host;

  /// The days offered, earliest first: the vote rows' order (MvpPoll).
  final List<PollDayView> days;

  /// The days with the most Can first, a tie keeping the earlier day
  /// first: the host's Pick rows (MvpPollHost).
  final List<PollDayView> ranked;

  /// The group's active members.
  final int memberCount;

  /// How many of them have voted on at least one day (decision 2).
  final int answeredCount;

  /// The members but you and the host with no vote yet, in the order
  /// they joined.
  final List<PollUnanswered> unanswered;

  /// By day, the active members its pick marks Going: those who said Can
  /// and the host (`pick_poll_day`).
  final Map<String, Set<String>> goingIds;

  /// How many days you haven't answered.
  int get leftToAnswer => days.where((day) => day.myVote == null).length;

  /// Of [members], the group's active members, those a pick of
  /// [optionId] leaves to reply, in [members]' order.
  List<CrewMember> leftToReply(String optionId, List<CrewMember> members) {
    final going = goingIds[optionId] ?? const {};
    return [
      for (final member in members)
        if (!going.contains(member.id)) member,
    ];
  }

  /// [poll] with [personId]'s votes in [picked] in place of theirs: a vote
  /// just tapped counts, and they have answered.
  static PollDetail _withPicked(
    PollDetail poll,
    String personId,
    Map<String, bool> picked,
  ) {
    if (picked.isEmpty) return poll;
    final votes = {
      for (final entry in poll.votes.entries) entry.key: {...entry.value},
    };
    for (final entry in picked.entries) {
      (votes[entry.key] ??= {})[personId] = entry.value;
    }
    return PollDetail(
      options: poll.options,
      votes: votes,
      votedAt: {
        ...poll.votedAt,
        personId: poll.votedAt[personId] ?? DateTime.utc(0),
      },
    );
  }

  static int _daysSince(
    DateTime moment,
    CalendarDay today,
    PhoneTimeZone zone,
  ) {
    final days = zone.dayOf(moment).daysUntil(today);
    return days < 0 ? 0 : days;
  }

  @override
  bool operator ==(Object other) =>
      other is PollView &&
      other.event == event &&
      other.hosting == hosting &&
      other.host == host &&
      listEquals(other.days, days) &&
      listEquals(other.ranked, ranked) &&
      other.memberCount == memberCount &&
      other.answeredCount == answeredCount &&
      listEquals(other.unanswered, unanswered);

  @override
  int get hashCode => Object.hash(
    event,
    hosting,
    host,
    Object.hashAll(days),
    Object.hashAll(ranked),
    memberCount,
    answeredCount,
    Object.hashAll(unanswered),
  );
}
