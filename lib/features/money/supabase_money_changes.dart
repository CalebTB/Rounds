import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Costs and shares as they change, from Supabase Realtime on `expenses`
/// and `expense_shares`, both in the `supabase_realtime` publication
/// (Sprint 10's migration). Realtime checks each table's select policy, so
/// a phone hears only its own group's costs.
///
/// Each stream opens a channel of its own when it is listened to and
/// removes it when it is let go. Every insert, update and delete is heard:
/// a delete carries only the old row's key, which is enough, since a
/// change carries nothing on and the screen reads again. The stream also
/// fires each time the channel joins, the first time and after a lost
/// connection. It never fails; while it can't join it is quiet.
class SupabaseMoneyChanges {
  SupabaseMoneyChanges(this._client);

  final SupabaseClient _client;

  static const _tables = ['expenses', 'expense_shares'];

  /// Each channel's own topic, so two screens never share one.
  static var _opened = 0;

  Stream<void> all() {
    RealtimeChannel? channel;
    late final StreamController<void> changes;
    changes = StreamController<void>(
      onListen: () {
        void changed(PostgresChangePayload _) {
          if (!changes.isClosed) changes.add(null);
        }

        final open = _client.channel('money:${++_opened}');
        for (final table in _tables) {
          open.onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: table,
            callback: changed,
          );
        }
        channel = open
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
