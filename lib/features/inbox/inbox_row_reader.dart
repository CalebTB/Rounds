import '../../core/clock/calendar_day.dart';
import '../../core/pushes/push_kind.dart';
import '../events/event_start.dart';
import '../nudge_voice/voiced_nudge.dart';
import 'inbox_item.dart';

/// Reads one `notifications` row, as PostgREST returns it, into an
/// [InboxItem]. Only the inbox's repository uses it.
///
/// `data` holds the snapshots (the `create_pushes` migration): `title`,
/// `starts_at` (UTC ISO 8601) or `starts_on`, `time_zone`, `actor_name`,
/// and `changed` or `lead` for their kinds. A date poll's rows before its
/// pick (`poll_new`, `poll_nudge`) have no start; `poll_picked` has the
/// day picked (Sprint 7). A birthday (Sprint 8) has no event and no start:
/// `actor_id` and `actor_name` are the friend whose birthday it is. A chat
/// row (Sprint 9) adds `sender_ids`, everyone who wrote since it was last
/// read, latest first, and has a start only once its event has a day.
///
/// The money rows (Sprint 10, the `create_money` migration) hold amounts in
/// cents, never written out: a new cost (`expense_new`) its `expense_id`,
/// `amount_cents`, `share_cents` and `note`; a balance marked paid
/// (`balance_paid`, no event) `amount_cents` and `side`; a balance nudge
/// (`balance_nudge`, no event) `amount_cents`; the split of a Rounds+ pass
/// (`pass_split`, no event, plus-3) `share_cents` and `people_count`, and
/// its `actor_id` is whoever bought it.
///
/// A thing the host took off the bring list (`slot_removed`, Sprint 12,
/// the `create_bring_list` migration) holds its `label`.
///
/// Each row names its group (Sprint 16): `group_id`, and the group's name
/// through the embedded `groups(name)`.
///
/// A nudge written while its group had a voice (plus-2) holds it as
/// `voice`, and is read with what its push's sentence names
/// (`VoicedNudge`). With none, or one this build doesn't know, it is a
/// Standard nudge.
///
/// A crew chat's row (`crew_message`, Chat piece 2) is a chat row about
/// its group, with no event: `actor_name`, `sender_ids` and, should the
/// embedded name be missing, `group_name`. One with no `group_id` is left
/// out.
///
/// A friend's birthday plan's rows (bday-1) have no event: `actor_id` and
/// `actor_name` are the friend, and `plan_id` the plan. The heads-up
/// (`birthday_heads_up`) and the last call (`birthday_last_call`) are left
/// out without the plan, and the day's (`birthday_today`) without its
/// group. The card's (`birthday_card`) never reaches the bell.
///
/// An ask for photos (`photo_ask`, photos-2) has nobody behind it: `night`
/// says whether its event started in the evening.
abstract final class InboxRowReader {
  /// The columns it reads, with the name of the row's group (Sprint 16).
  static const columns =
      'id, kind, event_id, actor_id, data, created_at, group_id, groups(name)';

  /// The row as an item, or null for a kind this build doesn't know (a
  /// later sprint's), a row with no event of a kind about one
  /// (`PushKind.aboutEvent`), a row with no start of a kind
  /// that has a day (`InboxItem.hasDay`), a money row, a bring list row or
  /// an event nudge missing what its sentence says, or one whose fields can't be read: the list leaves it
  /// out rather than fail.
  static InboxItem? read(Map<String, dynamic> row) {
    try {
      return _read(row);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  static InboxItem? _read(Map<String, dynamic> row) {
    final kind = PushKind.fromServer(row['kind'] as String?);
    final eventId = row['event_id'] as String?;
    if (kind == null || (eventId == null && kind.aboutEvent)) return null;
    final data = switch (row['data']) {
      final Map<String, dynamic> map => map,
      _ => const <String, dynamic>{},
    };
    final start = _start(data);
    if (start == null && InboxItem.hasDay(kind)) return null;
    final amount = _cents(data['amount_cents']);
    final share = _cents(data['share_cents']);
    final people = _count(data['people_count']);
    final note = _text(data['note']);
    final expenseId = _text(data['expense_id']);
    final label = _text(data['label']);
    final paidBy = switch (data['side']) {
      'debtor' => InboxPaidBy.debtor,
      'creditor' => InboxPaidBy.creditor,
      _ => null,
    };
    final complete = switch (kind) {
      PushKind.expenseNew =>
        amount != null && share != null && note != null && expenseId != null,
      PushKind.balancePaid => amount != null && paidBy != null,
      PushKind.balanceNudge => amount != null,
      PushKind.passSplit => share != null && people != null,
      PushKind.slotRemoved => label != null,
      // Its crew chat is its group's (Chat piece 2).
      PushKind.crewMessage => row['group_id'] is String,
      // Read only with what it asks (nudges-1).
      PushKind.eventNudge =>
        InboxNudge.fromData(data['asks'], data['automatic']) != null,
      // A friend's birthday plan's rows name the friend, and the plan
      // they open, or for the day, the group whose crew chat it opens
      // (bday-1, Part B).
      PushKind.birthdayHeadsUp || PushKind.birthdayLastCall =>
        _text(data['actor_name']) != null && _text(data['plan_id']) != null,
      PushKind.birthdayToday =>
        _text(data['actor_name']) != null && row['group_id'] is String,
      // The card's push leaves no row (Decided 7); Part D's if it ever does.
      PushKind.birthdayCard => false,
      _ => true,
    };
    if (!complete) return null;
    final money = switch (kind) {
      PushKind.expenseNew ||
      PushKind.balancePaid ||
      PushKind.balanceNudge => true,
      _ => false,
    };
    return InboxItem(
      id: row['id'] as String,
      kind: kind,
      eventId: eventId,
      actorId: row['actor_id'] as String?,
      actorName: _text(data['actor_name']),
      title: _text(data['title']) ?? '',
      start: start,
      timeZone: _text(data['time_zone']),
      changed: {
        if (data['changed'] case final List<dynamic> changed)
          for (final part in changed)
            ?switch (part) {
              'time' => InboxChange.time,
              'place' => InboxChange.place,
              _ => null,
            },
      },
      lead: ReminderLead.fromServer(data['lead'] as String?),
      senderCount: switch (data['sender_ids']) {
        final List<dynamic> senders => senders.length,
        _ => 0,
      },
      expenseId: kind == PushKind.expenseNew ? expenseId : null,
      amountCents: money ? amount : null,
      shareCents: kind == PushKind.expenseNew || kind == PushKind.passSplit
          ? share
          : null,
      peopleCount: kind == PushKind.passSplit ? people : null,
      note: kind == PushKind.expenseNew ? note : null,
      paidBy: kind == PushKind.balancePaid ? paidBy : null,
      label: kind == PushKind.slotRemoved ? label : null,
      nudge: kind == PushKind.eventNudge
          ? InboxNudge.fromData(data['asks'], data['automatic'])
          : null,
      voiced: VoicedNudge.fromData(kind, data),
      planId: kind.isBirthdayPlan ? _text(data['plan_id']) : null,
      night: kind == PushKind.photoAsk && data['night'] == true,
      groupId: row['group_id'] as String?,
      groupName: switch (row['groups']) {
        {'name': final Object? name} => _text(name),
        _ => _text(data['group_name']),
      },
      createdAt: DateTime.parse(row['created_at'] as String).toUtc(),
    );
  }

  /// A whole number of cents, never below zero.
  static int? _cents(Object? value) =>
      value is int && value >= 0 ? value : null;

  /// How many people: at least one.
  static int? _count(Object? value) => value is int && value > 0 ? value : null;

  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value : null;

  static EventStart? _start(Map<String, dynamic> data) {
    final at = data['starts_at'];
    if (at is String) return StartsAt(DateTime.parse(at));
    final on = data['starts_on'];
    if (on is String) return StartsOn(CalendarDay.parse(on));
    return null;
  }
}
