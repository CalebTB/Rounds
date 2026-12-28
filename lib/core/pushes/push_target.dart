import 'package:flutter/foundation.dart';

import '../navigation/app_routes.dart';
import 'push_kind.dart';

/// What a push or a row of the bell's list is about, and so where tapping
/// it goes ("Tapping a push opens what it is about").
@immutable
class PushTarget {
  const PushTarget({
    required this.kind,
    this.eventId,
    this.expenseId,
    this.personId,
    this.groupId,
    this.planId,
  }) : assert(
         eventId != null ||
             kind == PushKind.birthdayHeadsUp ||
             kind == PushKind.birthdayLastCall ||
             kind == PushKind.birthdayCard ||
             kind == PushKind.birthdayToday ||
             kind == PushKind.birthday ||
             kind == PushKind.balancePaid ||
             kind == PushKind.balanceNudge ||
             kind == PushKind.passSplit ||
             (kind == PushKind.crewMessage && groupId != null),
       );

  final PushKind kind;

  /// The event it is about; null only for a kind about no event: a
  /// birthday, a balance marked paid, a balance nudge, the split of a pass
  /// or a crew chat's message (`PushKind.aboutEvent`).
  final String? eventId;

  /// For a new cost (`PushKind.expenseNew`): the cost, whose Expense
  /// screen it opens. Null when the push didn't name it, and it opens the
  /// cost's event instead.
  final String? expenseId;

  /// For a balance nudge (`PushKind.balanceNudge`) or the split of a pass
  /// (`PushKind.passSplit`): who nudged or split it, whom it opens Settle
  /// up with. Null when the push didn't name them, and it
  /// opens the Money tab instead.
  final String? personId;

  /// The group it is about (Sprint 16), from a push's `group_id`: tapping
  /// it selects that group first when it is another of the person's
  /// groups. Null when the push didn't carry one, and it opens in the
  /// selected group, as before. Always set for a crew chat's message,
  /// whose crew chat it opens.
  final String? groupId;

  /// For a birthday plan's kind (`PushKind.isBirthdayPlan`, bday-1): the
  /// plan, from a push's `plan_id`. Null when the push didn't carry one.
  final String? planId;

  /// The target in a push's data: `kind` and `event_id`, a new cost's
  /// `expense_id`, a balance nudge's or a pass split's `actor_id`, and `group_id`, as
  /// `send-push` writes them. Null when the kind is unknown, the event is
  /// missing for a kind about an event, or the group for a crew chat's
  /// message.
  ///
  /// A reaction or a mention (`chat_reaction`, `chat_mention`; chat piece
  /// 1, and a crew message's from Chat piece 2) has no bell row of its
  /// own, but opens its message's chat: read as that chat's message, an
  /// event's when it names one ([PushKind.chatMessage]), otherwise its
  /// group's crew chat ([PushKind.crewMessage]).
  static PushTarget? fromData(Map<String, Object?> data) {
    final name = data[kindKey] as String?;
    String? id(String key) => switch (data[key]) {
      final String value when value.isNotEmpty => value,
      _ => null,
    };
    final kind =
        PushKind.fromServer(name) ??
        (_aboutOneMessage.contains(name)
            ? (id(eventIdKey) == null
                  ? PushKind.crewMessage
                  : PushKind.chatMessage)
            : null);
    if (kind == null) return null;
    final expenseId = kind == PushKind.expenseNew ? id(expenseIdKey) : null;
    final personId = kind == PushKind.balanceNudge || kind == PushKind.passSplit
        ? id(actorIdKey)
        : null;
    final groupId = id(groupIdKey);
    if (kind.isBirthdayPlan) {
      return PushTarget(kind: kind, groupId: groupId, planId: id(planIdKey));
    }
    if (kind == PushKind.crewMessage) {
      if (groupId == null) return null;
      return PushTarget(kind: kind, groupId: groupId);
    }
    if (!kind.aboutEvent) {
      return PushTarget(kind: kind, personId: personId, groupId: groupId);
    }
    final eventId = id(eventIdKey);
    if (eventId == null) return null;
    return PushTarget(
      kind: kind,
      eventId: eventId,
      expenseId: expenseId,
      groupId: groupId,
    );
  }

  /// The pushes about one message, with no bell row, that open its chat.
  static const _aboutOneMessage = {'chat_reaction', 'chat_mention'};

  /// The names of the push data's fields, shared with `send-push`.
  static const kindKey = 'kind';
  static const eventIdKey = 'event_id';
  static const notificationIdKey = 'notification_id';
  static const expenseIdKey = 'expense_id';
  static const actorIdKey = 'actor_id';
  static const groupIdKey = 'group_id';
  static const planIdKey = 'plan_id';

  /// Where it opens: a birthday, the Crew tab, where the birthdays are
  /// (Sprint 8); a chat message, the event's chat over the Home tab, with
  /// no tab bar (Sprint 9), as does an ask for its photos (photos-2), and
  /// a crew chat's message its group's crew chat the same way (Chat piece
  /// 2); a balance marked paid, the Money tab, and a
  /// balance nudge, Settle up with whoever nudged inside the Home tab, or
  /// the Money tab when they aren't named (Sprint 10), and the split of a
  /// Rounds+ pass the same with whoever split it (plus-3); a new cost, its
  /// Expense screen inside the Home tab, or its event's page when the cost
  /// isn't named; a thing taken off the bring list, the event's Bring list
  /// inside the Home tab (Sprint 12); otherwise, inside the Home tab,
  /// keeping the tab bar, the event's Secret Santa once names are drawn,
  /// or the event page, which is also where a Secret Santa nudge is
  /// answered, under the RSVP (Sprint 16.6, decision 10), and where a
  /// nudge about answering, paying or bringing something is acted on
  /// (`event_nudge`, nudges-1). A friend's birthday plan's heads-up and
  /// last call open the plan inside the Home tab, and their birthday on
  /// the day their group's crew chat (bday-1).
  String get location {
    // Only the kinds about no event read no event (`PushKind.aboutEvent`).
    String event() => eventId!;
    final person = personId;
    final expense = expenseId;
    return switch (kind) {
      PushKind.birthday => AppRoutes.crew,
      PushKind.balancePaid => AppRoutes.money,
      PushKind.balanceNudge || PushKind.passSplit =>
        person == null
            ? AppRoutes.money
            : AppRoutes.settleOn(AppRoutes.home, person),
      PushKind.expenseNew =>
        expense == null
            ? AppRoutes.eventOn(AppRoutes.home, event())
            : AppRoutes.expenseOn(AppRoutes.home, expense),
      PushKind.chatMessage ||
      PushKind.photoAsk => AppRoutes.chatOn(AppRoutes.home, event()),
      // Always named for a crew chat's message (`fromData`).
      PushKind.crewMessage => AppRoutes.crewChatOn(AppRoutes.home, groupId!),
      PushKind.slotRemoved => AppRoutes.bringOn(AppRoutes.home, event()),
      PushKind.santaDrawn => AppRoutes.santaOn(AppRoutes.home, event()),
      PushKind.eventNew ||
      PushKind.eventChanged ||
      PushKind.eventCancelled ||
      PushKind.rsvpNudge ||
      PushKind.eventNudge ||
      PushKind.santaNudge ||
      PushKind.reminder ||
      PushKind.pollNew ||
      PushKind.pollNudge ||
      PushKind.pollPicked => AppRoutes.eventOn(AppRoutes.home, event()),
      // A friend's birthday plan inside Home (bday-1, Part B), or Home
      // when the push didn't name it.
      PushKind.birthdayHeadsUp || PushKind.birthdayLastCall =>
        planId == null
            ? AppRoutes.home
            : AppRoutes.birthdayPlan(AppRoutes.home, planId!),
      // A friend's birthday today: their group's crew chat over Home, as a
      // crew chat's message opens (Part B).
      PushKind.birthdayToday =>
        groupId == null
            ? AppRoutes.home
            : AppRoutes.crewChatOn(AppRoutes.home, groupId!),
      // Home until Part D gives it its place: the envelope over Home.
      PushKind.birthdayCard => AppRoutes.home,
    };
  }

  /// Whether [location] is a tab of its own, to go to rather than push
  /// over the screen the tap came from: the Crew tab or the Money tab.
  bool get opensTab =>
      kind == PushKind.birthday ||
      kind == PushKind.balancePaid ||
      ((kind == PushKind.balanceNudge || kind == PushKind.passSplit) &&
          personId == null);

  @override
  bool operator ==(Object other) =>
      other is PushTarget &&
      other.kind == kind &&
      other.eventId == eventId &&
      other.expenseId == expenseId &&
      other.personId == personId &&
      other.groupId == groupId &&
      other.planId == planId;

  @override
  int get hashCode =>
      Object.hash(kind, eventId, expenseId, personId, groupId, planId);

  @override
  String toString() =>
      'PushTarget(${kind.serverName}, $eventId, $expenseId, $personId, '
      '$groupId, $planId)';
}

/// A push that came in while the app is open: what it is about, and the
/// words the phone would have shown, for the in-app banner (Motion 9).
///
/// Two pushes are the same only with the same [notificationId], the bell
/// list's row the push was sent for: two alike pushes about one event are
/// still two arrivals, and each rings the bell.
@immutable
class PushArrival {
  const PushArrival({
    required this.target,
    this.notificationId,
    this.title,
    this.body,
  });

  final PushTarget target;

  /// The `notifications` row's id, from the push's data
  /// ([PushTarget.notificationIdKey]); null when the push didn't carry one.
  final String? notificationId;
  final String? title;
  final String? body;

  @override
  bool operator ==(Object other) =>
      other is PushArrival &&
      other.target == target &&
      other.notificationId == notificationId &&
      other.title == title &&
      other.body == body;

  @override
  int get hashCode => Object.hash(target, notificationId, title, body);
}
