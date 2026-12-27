import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Event photos as they change, from Supabase Realtime on `event_photos`,
/// under its select policy, so a phone hears only of photos it may see.
///
/// Each stream opens a channel of its own when it is listened to and
/// removes it when it is let go. It carries the photo's event for a new
/// photo or cover. A removed photo sends only its own id, so that is null,
/// as is the channel joining, the first time and after a lost connection:
/// anything may have changed since the last read. It never fails; while it
/// can't join it is quiet.
class SupabaseEventPhotoChanges {
  SupabaseEventPhotoChanges(this._client);

  final SupabaseClient _client;

  /// Each channel's own topic, so two screens never share one.
  static var _opened = 0;

  Stream<String?> all() {
    RealtimeChannel? channel;
    late final StreamController<String?> changes;
    void changed(String? eventId) {
      if (!changes.isClosed) changes.add(eventId);
    }

    changes = StreamController<String?>(
      onListen: () {
        channel = _client.channel('event_photos:${++_opened}')
          ..onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'event_photos',
            callback: (change) =>
                changed(change.newRecord['event_id'] as String?),
          )
          ..subscribe((status, _) {
            if (status == RealtimeSubscribeStatus.subscribed) changed(null);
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
