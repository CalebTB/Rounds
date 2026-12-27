import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'group_limits.dart';
import 'group_limits_repository.dart';

/// Asks the server function `group_limits`, and hears `group_passes`
/// change from Supabase Realtime (plus-1 put it in the `supabase_realtime`
/// publication).
class SupabaseGroupLimitsRepository implements GroupLimitsRepository {
  SupabaseGroupLimitsRepository(this._client);

  final SupabaseClient _client;

  static const _function = 'group_limits';
  static const _passes = 'group_passes';

  /// Each channel's own topic, so two listeners never share one.
  static var _opened = 0;

  @override
  Future<GroupLimits> read(String groupId) async {
    final answer = await _client.rpc<Map<String, dynamic>>(
      _function,
      params: {'group_id': groupId},
    );
    return GroupLimits.fromJson(answer);
  }

  /// Every insert, update and delete of a pass the signed-in person may
  /// read. It isn't narrowed to one group: a removed pass sends only its
  /// own id, and Realtime drops a delete narrowed by any other column.
  /// Passes change rarely, so hearing another group's costs one read.
  @override
  Stream<void> passChanges() {
    RealtimeChannel? channel;
    late final StreamController<void> changes;
    void changed() {
      if (!changes.isClosed) changes.add(null);
    }

    changes = StreamController<void>(
      onListen: () {
        channel = _client.channel('$_passes:${++_opened}')
          ..onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: _passes,
            callback: (_) => changed(),
          )
          ..subscribe((status, _) {
            // Joined, or joined again after a lost connection: a pass may
            // have changed meanwhile.
            if (status == RealtimeSubscribeStatus.subscribed) changed();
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
