import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// A crew chat's headcounts as they change, from Supabase Realtime on
/// `headcounts` and `headcount_answers`, both in the `supabase_realtime`
/// publication (the `headcounts_and_chat_polls` migration). Realtime
/// checks each table's select policy, so a phone hears only its own
/// groups', and never the answer of someone it blocked.
///
/// As the chat's own changes (`SupabaseChatChanges`): the stream opens its
/// own channel when listened to and removes it when let go, fires each
/// time the channel joins, and is quiet while it can't. Inserts and
/// updates (a close, an answer changed) are heard for the one group, by
/// the copied `group_id`. A taken-back answer is a delete, which reaches
/// every listener with the row's own id alone (Part A, A3): it is heard as
/// "read again", never counted.
class SupabaseHeadcountChanges {
  SupabaseHeadcountChanges(this._client);

  final SupabaseClient _client;

  static const _headcounts = 'headcounts';
  static const _answers = 'headcount_answers';

  /// Each channel's own topic, so two listeners never share one.
  static var _opened = 0;

  Stream<void> forGroup(String groupId) {
    RealtimeChannel? channel;
    late final StreamController<void> changes;
    changes = StreamController<void>(
      onListen: () {
        void changed(PostgresChangePayload _) {
          if (!changes.isClosed) changes.add(null);
        }

        final inGroup = PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'group_id',
          value: groupId,
        );
        final opened = _client.channel('$_headcounts:$groupId:${++_opened}');
        for (final table in [_headcounts, _answers]) {
          for (final event in [
            PostgresChangeEvent.insert,
            PostgresChangeEvent.update,
          ]) {
            opened.onPostgresChanges(
              event: event,
              schema: 'public',
              table: table,
              filter: inGroup,
              callback: changed,
            );
          }
        }
        opened.onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: _answers,
          callback: changed,
        );
        channel = opened
          ..subscribe((status, _) {
            // Joined, or joined again: an answer may have landed meanwhile.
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
