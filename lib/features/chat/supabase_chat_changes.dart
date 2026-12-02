import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// An event's chat as it changes, from Supabase Realtime on
/// `event_messages`, which is in the `supabase_realtime` publication
/// (Sprint 9's migration). Realtime checks the table's select policy for
/// each insert, so a phone hears only its own group's messages, and never
/// one from someone it blocked.
///
/// Like `SupabaseAnswerChanges`: the stream opens its own channel when
/// listened to and removes it when let go, and fires each time the channel
/// joins, since a message may have landed while it was away. It never
/// fails; while it can't join it is quiet.
///
/// Inserts are heard for the one event. A delete reaches subscribers with
/// the row's id alone, so it can't be filtered by event: every delete the
/// phone hears fires, and the screen reads again. Deletes are rare: a
/// sender's own, a cancel, and the 7-day clear.
class SupabaseChatChanges {
  SupabaseChatChanges(this._client);

  final SupabaseClient _client;

  static const _table = 'event_messages';

  /// Each channel's own topic, so two listeners never share one.
  static var _opened = 0;

  Stream<void> forEvent(String eventId) {
    RealtimeChannel? channel;
    late final StreamController<void> changes;
    changes = StreamController<void>(
      onListen: () {
        void changed(PostgresChangePayload _) {
          if (!changes.isClosed) changes.add(null);
        }

        channel = _client.channel('$_table:$eventId:${++_opened}')
          ..onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: _table,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'event_id',
              value: eventId,
            ),
            callback: changed,
          )
          ..onPostgresChanges(
            event: PostgresChangeEvent.delete,
            schema: 'public',
            table: _table,
            callback: changed,
          )
          ..subscribe((status, _) {
            // Joined, or joined again after a lost connection: a message
            // may have come or gone since the screen last read.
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
