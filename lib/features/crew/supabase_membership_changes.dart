import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// A person's own memberships as they change, from Supabase Realtime on
/// `memberships`, which is in the `supabase_realtime` publication (Sprint
/// 8's migration). A person can always read their own membership rows, a
/// left or removed one included, so the update that removes them reaches
/// their phone.
///
/// Like `SupabaseAnswerChanges`: the stream opens its own channel when
/// listened to and removes it when let go, fires on each insert and
/// update, and fires each time the channel joins, since a change may have
/// landed while it was away. It never fails; while it can't join it is
/// quiet.
class SupabaseMembershipChanges {
  SupabaseMembershipChanges(this._client);

  final SupabaseClient _client;

  static const _table = 'memberships';

  /// Each channel's own topic, so two listeners never share one.
  static var _opened = 0;

  Stream<void> forPerson(String personId) {
    final filter = PostgresChangeFilter(
      type: PostgresChangeFilterType.eq,
      column: 'user_id',
      value: personId,
    );
    RealtimeChannel? channel;
    late final StreamController<void> changes;
    changes = StreamController<void>(
      onListen: () {
        void changed(PostgresChangePayload _) {
          if (!changes.isClosed) changes.add(null);
        }

        channel = _client.channel('$_table:$personId:${++_opened}')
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
