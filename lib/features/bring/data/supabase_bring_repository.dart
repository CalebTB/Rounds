import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/bring_list.dart';
import '../models/slot.dart';
import 'bring_failure.dart';
import 'bring_repository.dart';

/// The bring list in `slots`, with its event's group and host from
/// `events`, and the server functions `add_slot`, `claim_slot`,
/// `unclaim_slot` and `remove_slot`.
///
/// The access rules decide what comes back: only the event group's active
/// members read the event and its list. Every read names its columns, and
/// no profile is embedded: the tiles' faces come from the crew group.
///
/// Every request's error is read by its SQLSTATE alone ([_problemFor]).
/// Nothing reads with `.maybeSingle()`, which loses the SQLSTATE (see
/// `SupabaseEventsRepository`): a single row is read as a list of at most
/// one.
class SupabaseBringRepository implements BringRepository {
  SupabaseBringRepository(this._client);

  final SupabaseClient _client;

  static const _events = 'events';
  static const _slots = 'slots';
  static const _eventColumns = 'group_id, creator_id';
  static const _slotColumns =
      'id, event_id, label, added_by, created_at, claimed_by, claimed_at';

  @override
  Future<BringList> load(String eventId, {required String personId}) => _call(
    () async {
      final [events, slots] = await Future.wait<PostgrestList>([
        _client.from(_events).select(_eventColumns).eq('id', eventId).limit(1),
        _client
            .from(_slots)
            .select(_slotColumns)
            .eq('event_id', eventId)
            .order('created_at', ascending: true)
            .order('id', ascending: true),
      ]);
      if (events.isEmpty) throw const BringFailure(BringProblem.notFound);
      final event = events.single;
      return BringList.sorted(
        eventId: eventId,
        groupId: event['group_id'] as String?,
        hostId: event['creator_id'] as String,
        personId: personId,
        slots: slots.map(_slotFrom),
      );
    },
  );

  @override
  Future<Slot> add(String eventId, String label) =>
      _row('add_slot', {'slot_event_id': eventId, 'slot_label': label.trim()});

  @override
  Future<Slot> claim(String slotId) =>
      _row('claim_slot', {'target_slot_id': slotId});

  @override
  Future<void> undo(String slotId) => _call(
    () => _client.rpc<void>('unclaim_slot', params: {'target_slot_id': slotId}),
  );

  @override
  Future<void> remove(String slotId) => _call(
    () => _client.rpc<void>('remove_slot', params: {'target_slot_id': slotId}),
  );

  /// Calls a server function that returns one `slots` row.
  Future<Slot> _row(String function, Map<String, Object?> params) =>
      _call(() async {
        final answer = await _client.rpc<Object?>(function, params: params);
        final row = switch (answer) {
          Map<String, dynamic>() => answer,
          List(isNotEmpty: true, :final first) => first as Map<String, dynamic>,
          _ => throw const BringFailure(BringProblem.unreachable),
        };
        return _slotFrom(row);
      });

  static Slot _slotFrom(Map<String, dynamic> row) {
    final claimedAt = row['claimed_at'] as String?;
    return Slot(
      id: row['id'] as String,
      eventId: row['event_id'] as String,
      label: row['label'] as String,
      addedBy: row['added_by'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
      claimedBy: row['claimed_by'] as String?,
      claimedAt: claimedAt == null ? null : DateTime.parse(claimedAt),
    );
  }

  /// Runs a request, and turns its error into a [BringFailure] by the
  /// error's code alone. No answer at all, or one that can't be read, is
  /// the server not reached.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on BringFailure {
      rethrow;
    } on PostgrestException catch (error) {
      throw BringFailure(_problemFor(error.code));
    } on Exception {
      throw const BringFailure(BringProblem.unreachable);
    }
  }

  /// The problem a server error's SQLSTATE names
  /// (`20261203052538_create_bring_list.sql`).
  static BringProblem _problemFor(String? code) => switch (code) {
    'RD041' => BringProblem.taken,
    'RD042' => BringProblem.alreadyClaimed,
    'RD043' => BringProblem.notYours,
    'RD015' => BringProblem.cancelled,
    'RD039' => BringProblem.off,
    'RD040' || 'RD007' || 'RD001' => BringProblem.notFound,
    'RD044' => BringProblem.tooMany,
    '23514' => BringProblem.badLabel,
    '42501' => BringProblem.refused,
    _ => BringProblem.unreachable,
  };
}
