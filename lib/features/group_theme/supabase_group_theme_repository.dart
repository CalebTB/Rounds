import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/theme.dart';
import 'group_theme_repository.dart';

/// Reads the table `group_themes`, whose rows the person may read are their
/// groups' only, hears it change from Supabase Realtime, and picks through
/// the server function `set_group_theme`: nobody writes the table.
class SupabaseGroupThemeRepository implements GroupThemeRepository {
  SupabaseGroupThemeRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'group_themes';
  static const _pick = 'set_group_theme';

  /// Each channel's own topic, so two listeners never share one.
  static var _opened = 0;

  @override
  Future<Map<String, GroupTheme>> read() async {
    final rows = await _client.from(_table).select('group_id, theme');
    return {
      for (final row in rows)
        row['group_id'] as String: GroupTheme.named(row['theme'] as String?),
    };
  }

  @override
  Future<void> set(String groupId, GroupTheme theme) => _client.rpc<void>(
    _pick,
    params: {'group_id': groupId, 'theme': theme.name},
  );

  @override
  Stream<void> changes() {
    RealtimeChannel? channel;
    late final StreamController<void> changes;
    void changed() {
      if (!changes.isClosed) changes.add(null);
    }

    changes = StreamController<void>(
      onListen: () {
        channel = _client.channel('$_table:${++_opened}')
          ..onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: _table,
            callback: (_) => changed(),
          )
          ..subscribe((status, _) {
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
