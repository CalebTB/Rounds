import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Answers as they are made and changed, from Supabase Realtime on
/// `rsvps`, which is in the `supabase_realtime` publication (Sprint 5's
/// migration). Realtime checks `rsvps`' select policy for each change, so
/// a phone hears only answers to its own group's events.
///
/// Each stream opens a channel of its own when it is listened to and
/// removes it when it is let go, so a screen hears answers only while it
/// shows. Inserts and updates are heard; an answer is never deleted from
/// the app, and a delete's old row wouldn't be checked against the policy.
///
/// A change carries nothing on: the screen reads again. The stream also
/// fires each time the channel joins: the first time, since an answer may
/// have changed between the screen's own read and the join, and again
/// after a lost connection, since one may have changed while it was away.
/// It never fails; while it can't join it is quiet, and a pull down still
/// refreshes.
class SupabaseAnswerChanges {
  SupabaseAnswerChanges(this._client);

  final SupabaseClient _client;

  static const _table = 'rsvps';

  /// Each channel's own topic, so two screens never share one.
  static var _opened = 0;

  /// Answers to the event with [eventId].
  Stream<void> forEvent(String eventId) => _changes(
    'event-$eventId',
    PostgresChangeFilter(
      type: PostgresChangeFilterType.eq,
      column: 'event_id',
      value: eventId,
    ),
  );

  /// Answers to any event the caller can see: their group's, since a
  /// person is in one group at most. `rsvps` has no group column to filter
  /// on; the select policy does the narrowing.
  Stream<void> forGroup(String groupId) => _changes('group-$groupId', null);

  Stream<void> _changes(String topic, PostgresChangeFilter? filter) {
    RealtimeChannel? channel;
    late final StreamController<void> changes;
    changes = StreamController<void>(
      onListen: () {
        void changed(PostgresChangePayload _) {
          if (!changes.isClosed) changes.add(null);
        }

        channel = _client.channel('$_table:$topic:${++_opened}')
          ..onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: _table,
            filter: filter,
            callback: changed,
          )
          ..onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: _table,
            filter: filter,
            callback: changed,
          )
          ..subscribe((status, _) {
            // Joined, or joined again after a lost connection: something
            // may have changed since the screen last read.
            if (status == RealtimeSubscribeStatus.subscribed &&
                !changes.isClosed) {
              changes.add(null);
            }
          });
      },
      onCancel: () async {
        final open = channel;
        channel = null;
        if (open != null) await _client.removeChannel(open);
      },
    );
    return changes.stream;
  }
}
