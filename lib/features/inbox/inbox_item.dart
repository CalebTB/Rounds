import 'package:flutter/foundation.dart';

import '../../core/pushes/push_kind.dart';
import '../../core/pushes/push_target.dart';
import '../events/event_start.dart';
import '../nudge_voice/voiced_nudge.dart';

/// What an event-changed row says moved: its time, its place, or both.
enum InboxChange { time, place }

/// What a row asks of you, when it asks anything: your RSVP to the event,
/// your answer to its Secret Santa, your vote on its date poll, or paying
/// back the person behind it (Sprint 10).
enum InboxAsk { rsvp, santa, poll, pay }

/// What an `event_nudge` row (nudges-1) asks, and who sent it: the host by
/// hand, or Rounds by itself ([autoAnswer], [autoOther]). Its words and
/// whether it asks your RSVP follow from it.
enum InboxNudge {
  /// The host asked you to answer, and nothing else.
  answer,

  /// The host asked you to answer, and to pay or bring something too.
  answerAndMore,

  /// The host asked you to pay or bring something.
  other,

  /// Rounds asked by itself, to answer among other things.
  autoAnswer,

  /// Rounds asked by itself, to pay or bring something.
  autoOther;

  /// Read from an `event_nudge` row's `data.asks` and `data.automatic`;
  /// null when it asks nothing this build knows.
  static InboxNudge? fromData(Object? asks, Object? automatic) {
    if (asks is! List<dynamic>) return null;
    final known = asks.where(
      (ask) => const ['answer', 'pay', 'bring'].contains(ask),
    );
    if (known.isEmpty) return null;
    final answering = known.contains('answer');
    if (automatic == true) return answering ? autoAnswer : autoOther;
    if (!answering) return other;
    return known.length == 1 ? answer : answerAndMore;
  }

  /// Whether it asks you to answer the event.
  bool get asksToAnswer =>
      this == answer || this == answerAndMore || this == autoAnswer;
}

/// Who marked a balance paid, told to the other side: the person who owed
/// ("Jordan marked the $18 they owed you as paid.") or the person owed
/// ("Sam marked the $12 you owed them as paid."). `data.side` on the
/// server.
enum InboxPaidBy { debtor, creditor }

/// One row of the bell's list (MvpInbox): what happened, about which
/// event, who did it, and when it was written. A birthday is about no
/// event: its actor is the friend whose birthday it is (Sprint 8). A chat
/// row stands for every message since the chat was last read: its actor
/// is the latest sender (Sprint 9). A new cost is about its event, its
/// actor the payer; a balance marked paid or nudged is about no event, its
/// actor who marked or nudged (Sprint 10). A thing taken off the bring
/// list is about its event, its actor the host (Sprint 12). A crew chat's
/// row is about its group, not an event, and stands for every message
/// since the crew chat was last read (Chat piece 2). The split of a Rounds+
/// pass is about its group too, its actor whoever bought it (plus-3).
///
/// Its words are snapshots taken when it was written (`notifications.data`),
/// so it reads the same later: the event's [title] and [start] as they
/// were, and the [actorName] of whoever did it. The phone writes the start
/// in its own zone.
@immutable
class InboxItem {
  const InboxItem({
    required this.id,
    required this.kind,
    this.eventId,
    required this.title,
    required this.createdAt,
    this.start,
    this.actorId,
    this.actorName,
    this.timeZone,
    this.changed = const {},
    this.lead,
    this.senderCount = 0,
    this.expenseId,
    this.amountCents,
    this.shareCents,
    this.peopleCount,
    this.note,
    this.paidBy,
    this.label,
    this.groupId,
    this.groupName,
    this.nudge,
    this.voiced,
    this.planId,
    this.night = false,
  });

  final String id;
  final PushKind kind;

  /// The event it is about. Tapping the row opens it, or its Secret Santa.
  /// Null for a birthday, whose row opens the Crew tab, and a crew chat's,
  /// whose row opens the crew chat.
  final String? eventId;

  /// Who did it: the host for an event, a nudge or a draw, or the friend
  /// whose birthday it is. Null for a reminder.
  final String? actorId;

  /// Their name when it was written, or null when there is no actor or it
  /// wasn't kept.
  final String? actorName;

  /// The event's title when it was written; empty for a birthday.
  final String title;

  /// The event's start when it was written; null for a date poll's rows
  /// before its pick (`poll_new`, `poll_nudge`), which have no day yet.
  final EventStart? start;

  /// The event's own zone, as an IANA name.
  final String? timeZone;

  /// For [PushKind.eventChanged]: what moved.
  final Set<InboxChange> changed;

  /// For [PushKind.reminder]: how far ahead it came.
  final ReminderLead? lead;

  /// For [PushKind.chatMessage] and [PushKind.crewMessage]: how many
  /// people wrote in the chat since
  /// it was last read, the latest sender ([actorName]) included
  /// (`data.sender_ids`). 0 for every other kind.
  final int senderCount;

  /// For [PushKind.expenseNew]: the cost, whose Expense screen it opens.
  final String? expenseId;

  /// For a money kind: the whole cost ([PushKind.expenseNew]), the sum
  /// marked paid ([PushKind.balancePaid]), or all you owed when nudged
  /// ([PushKind.balanceNudge]), in cents. Null for every other kind. A
  /// pass's split ([PushKind.passSplit]) says only your share.
  final int? amountCents;

  /// For [PushKind.expenseNew] and [PushKind.passSplit]: your share of it,
  /// in cents.
  final int? shareCents;

  /// For [PushKind.passSplit]: how many the pass is split between, whoever
  /// bought it too when they are in it (`data.people_count`).
  final int? peopleCount;

  /// For [PushKind.expenseNew]: what it was for ("Groceries").
  final String? note;

  /// For [PushKind.balancePaid]: who marked it.
  final InboxPaidBy? paidBy;

  /// For [PushKind.slotRemoved]: the thing taken off the bring list, as it
  /// was written ("Cranberry sauce").
  final String? label;

  /// For [PushKind.eventNudge]: what it asks, and whether Rounds sent it
  /// by itself. Null for every other kind.
  final InboxNudge? nudge;

  /// For a nudge sent in the Playful or Dry voice (plus-2): the sentence
  /// its push had, which its row says again. Null for a Standard nudge,
  /// which reads as it always did, and for every other kind.
  final VoicedNudge? voiced;

  /// For a friend's birthday plan's rows (`PushKind.isBirthdayPlan`,
  /// bday-1): the plan, which the heads-up's and the last call's rows
  /// open (`data.plan_id`). Null for every other kind.
  final String? planId;

  /// For [PushKind.photoAsk] (photos-2): whether the event started in the
  /// evening, so its photos are "from last night" (`data.night`).
  final bool night;

  /// The group the row is about (Sprint 16): tapping a row about another
  /// group switches to it first. Null on a row from before it was set.
  final String? groupId;

  /// That group's name, which starts the row's meta line: "The Usuals ·
  /// 2 hours ago".
  final String? groupName;

  /// When it was written, in UTC: after the time you last opened the list
  /// is New.
  final DateTime createdAt;

  /// Where tapping it goes: a new cost's Expense screen, a balance
  /// nudge's or a pass split's Settle up with whoever sent it, and a birthday plan's row its
  /// plan.
  PushTarget get target => PushTarget(
    kind: kind,
    eventId: eventId,
    expenseId: kind == PushKind.expenseNew ? expenseId : null,
    personId: kind == PushKind.balanceNudge || kind == PushKind.passSplit
        ? actorId
        : null,
    groupId: groupId,
    planId: kind.isBirthdayPlan ? planId : null,
  );

  /// What it asks of you until you answer: a new event or a nudge to reply
  /// asks your RSVP, a Secret Santa nudge your answer to it, a new date
  /// poll or a nudge to vote your vote, and a new cost you're in or a
  /// balance nudge or a pass's split paying its actor back; an event nudge your RSVP when it
  /// asks you to answer (nudges-1). Null for the rest, which only tell.
  InboxAsk? get asks => switch (kind) {
    PushKind.eventNew || PushKind.rsvpNudge => InboxAsk.rsvp,
    PushKind.eventNudge when nudge?.asksToAnswer ?? false => InboxAsk.rsvp,
    PushKind.santaNudge => InboxAsk.santa,
    PushKind.pollNew || PushKind.pollNudge => InboxAsk.poll,
    PushKind.expenseNew ||
    PushKind.balanceNudge ||
    PushKind.passSplit => InboxAsk.pay,
    _ => null,
  };

  /// Whether its row has a day to say: every kind but a date poll's rows
  /// before its pick, a birthday, which is today, a chat row, whose event
  /// may be a poll with no day yet and which says none, and the money
  /// rows, which say amounts instead, a thing taken off the bring list,
  /// which says the thing, a birthday plan's rows (bday-1), and an ask for
  /// photos, which says when the event was in its own words (photos-2).
  static bool hasDay(PushKind kind) => switch (kind) {
    PushKind.pollNew ||
    PushKind.pollNudge ||
    PushKind.birthday ||
    PushKind.chatMessage ||
    PushKind.crewMessage ||
    PushKind.expenseNew ||
    PushKind.balancePaid ||
    PushKind.balanceNudge ||
    PushKind.slotRemoved ||
    PushKind.birthdayHeadsUp ||
    PushKind.birthdayLastCall ||
    PushKind.birthdayCard ||
    PushKind.birthdayToday ||
    PushKind.passSplit ||
    PushKind.photoAsk => false,
    _ => true,
  };

  /// Whether it is New against [seenBefore], when the list was last opened
  /// before this time: written after it, or the list was never opened.
  bool isNewSince(DateTime? seenBefore) =>
      seenBefore == null || createdAt.isAfter(seenBefore);

  @override
  bool operator ==(Object other) =>
      other is InboxItem &&
      other.id == id &&
      other.kind == kind &&
      other.eventId == eventId &&
      other.actorId == actorId &&
      other.actorName == actorName &&
      other.title == title &&
      other.start == start &&
      other.timeZone == timeZone &&
      setEquals(other.changed, changed) &&
      other.lead == lead &&
      other.senderCount == senderCount &&
      other.expenseId == expenseId &&
      other.amountCents == amountCents &&
      other.shareCents == shareCents &&
      other.peopleCount == peopleCount &&
      other.note == note &&
      other.paidBy == paidBy &&
      other.label == label &&
      other.groupId == groupId &&
      other.groupName == groupName &&
      other.nudge == nudge &&
      other.voiced == voiced &&
      other.planId == planId &&
      other.night == night &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hashAll([
    id,
    kind,
    eventId,
    actorId,
    actorName,
    title,
    start,
    timeZone,
    Object.hashAllUnordered(changed),
    lead,
    senderCount,
    expenseId,
    amountCents,
    shareCents,
    peopleCount,
    note,
    paidBy,
    label,
    groupId,
    groupName,
    nudge,
    voiced,
    planId,
    night,
    createdAt,
  ]);

  @override
  String toString() => 'InboxItem(${kind.serverName}, $title, $createdAt)';
}
