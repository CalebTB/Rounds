import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/pushes/push_kind.dart';
import 'inbox_failure.dart';
import 'inbox_item.dart';
import 'inbox_repository.dart';
import 'inbox_row_reader.dart';

/// The bell's list in `notifications`, the seen time through the server
/// functions `inbox_seen_at` and `mark_inbox_seen`, and whether a row's
/// question is still open, from the caller's own `rsvps`,
/// `ss_participants` and `date_poll_votes` rows on the events it names.
///
/// The access rules give each person their own rows only, about events in
/// a group they are still in; nothing here filters by person but the
/// answers, which everyone in the group can read.
///
/// Every request's error is read by its SQLSTATE alone
/// (`inboxProblemForCode`). Nothing reads with `.maybeSingle()`, which
/// loses the code (see `SupabaseEventsRepository`).
class SupabaseInboxRepository implements InboxRepository {
  SupabaseInboxRepository(this._client);

  final SupabaseClient _client;

  static const _notifications = 'notifications';
  static const _events = 'events';

  /// An event that can still be answered: not cancelled.
  static const _scheduled = 'scheduled';

  /// A date poll still open: not picked, not cancelled.
  static const _polling = 'polling';

  @override
  Future<List<InboxItem>> recent({int limit = InboxRepository.listLimit}) =>
      _call(() async {
        final rows = await _client
            .from(_notifications)
            .select(InboxRowReader.columns)
            .order('created_at', ascending: false)
            .order('id', ascending: true)
            .limit(limit);
        return [for (final row in rows) ?InboxRowReader.read(row)];
      });

  @override
  Future<DateTime?> markSeen() =>
      _call(() async => _moment(await _client.rpc<Object?>('mark_inbox_seen')));

  @override
  Future<int> newCount({int limit = InboxRepository.listLimit}) =>
      _call(() async {
        final seen = _moment(await _client.rpc<Object?>('inbox_seen_at'));
        var query = _client.from(_notifications).select('id, kind');
        if (seen != null) {
          query = query.gt('created_at', seen.toIso8601String());
        }
        final rows = await query
            .order('created_at', ascending: false)
            .order('id', ascending: true)
            .limit(limit);
        // Only rows the list shows: a later sprint's kinds wait for it.
        return rows
            .where((row) => PushKind.fromServer(row['kind'] as String?) != null)
            .length;
      });

  @override
  Future<Unanswered> unanswered({
    required String personId,
    required Set<String> rsvpEvents,
    required Set<String> santaEvents,
    Set<String> pollEvents = const {},
    required DateTime now,
  }) => _call(() async {
    final ids = {...rsvpEvents, ...santaEvents};
    final poll = await _pollsUnvoted(personId, pollEvents);
    if (ids.isEmpty) return (rsvp: <String>{}, santa: <String>{}, poll: poll);
    // Each event that is still on, with the caller's own answers only.
    final rows = await _client
        .from(_events)
        .select(
          'id, rsvps(user_id), '
          'secret_santa(drawn_at, ss_participants(user_id))',
        )
        .inFilter('id', ids.toList()..sort())
        .eq('status', _scheduled)
        .gt('ends_at', now.toUtc().toIso8601String())
        .eq('rsvps.user_id', personId)
        .eq('secret_santa.ss_participants.user_id', personId);
    final rsvp = <String>{};
    final santa = <String>{};
    for (final row in rows) {
      final id = row['id'] as String;
      if (rsvpEvents.contains(id) && _isEmpty(row['rsvps'])) rsvp.add(id);
      final game = _one(row['secret_santa']);
      if (santaEvents.contains(id) &&
          game != null &&
          game['drawn_at'] == null &&
          _isEmpty(game['ss_participants'])) {
        santa.add(id);
      }
    }
    return (rsvp: rsvp, santa: santa, poll: poll);
  });

  /// Which of [ids] are date polls still open where [personId] hasn't
  /// voted on any day: each poll's days, with the caller's own votes only.
  Future<Set<String>> _pollsUnvoted(String personId, Set<String> ids) async {
    if (ids.isEmpty) return {};
    final rows = await _client
        .from(_events)
        .select('id, date_poll_options(date_poll_votes(user_id))')
        .inFilter('id', ids.toList()..sort())
        .eq('status', _polling)
        .eq('date_poll_options.date_poll_votes.user_id', personId);
    return {
      for (final row in rows)
        if (_noVotes(row['date_poll_options'])) row['id'] as String,
    };
  }

  /// Whether none of a poll's days holds a vote.
  static bool _noVotes(Object? options) => switch (options) {
    final List<dynamic> days => days.every(
      (day) => day is Map<String, dynamic> && _isEmpty(day['date_poll_votes']),
    ),
    _ => true,
  };

  /// A `timestamptz` a server function returned, or null.
  static DateTime? _moment(Object? value) =>
      value is String ? DateTime.parse(value).toUtc() : null;

  static bool _isEmpty(Object? embedded) => switch (embedded) {
    List(:final isEmpty) => isEmpty,
    _ => true,
  };

  /// PostgREST embeds a one-to-one row as an object, or null when there is
  /// none; as a list if it can't tell the link is one-to-one.
  static Map<String, dynamic>? _one(Object? embedded) => switch (embedded) {
    final Map<String, dynamic> row => row,
    [final Map<String, dynamic> row, ...] => row,
    _ => null,
  };

  /// Runs a request, and turns its error into an [InboxFailure] by the
  /// error's code alone. No answer at all, or one that can't be read, is
  /// the server not reached.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on InboxFailure {
      rethrow;
    } on PostgrestException catch (error) {
      throw InboxFailure(inboxProblemForCode(error.code));
    } on Exception {
      throw const InboxFailure(InboxProblem.unreachable);
    }
  }
}
