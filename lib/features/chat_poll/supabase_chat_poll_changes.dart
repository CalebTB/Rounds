import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../chat/chat_room.dart';

/// A chat's polls as they change, from Supabase Realtime on `chat_polls`
/// and `chat_poll_votes`, both in the `supabase_realtime` publication (the
/// `headcounts_and_chat_polls` migration). Realtime checks each table's
/// select policy, so a phone hears only its own chats', and never the
/// vote of someone it blocked.
///
/// As the headcount's (`SupabaseHeadcountChanges`): the stream opens its
/// own channel when listened to and removes it when let go, fires each
/// time the channel joins, and is quiet while it can't. Inserts and
/// updates (a close, a vote) are heard for the one chat, by the copied
/// `event_id` or `group_id`. A taken-back or moved vote is a delete,
/// which reaches every listener with the row's own id alone (Part A, A3):
/// it is heard as "read again", never counted.
class SupabaseChatPollChanges {
  SupabaseChatPollChanges(this._client);

  final SupabaseClient _client;

  static const _polls = 'chat_polls';
  static const _votes = 'chat_poll_votes';

  /// Each channel's own topic, so two listeners never share one.
  static var _opened = 0;

  Stream<void> forRoom(ChatRoom room) {
    final (column, value) = switch (room) {
      EventChatRoom(:final eventId) => ('event_id', eventId),
      GroupChatRoom(:final groupId) => ('group_id', groupId),
    };
    RealtimeChannel? channel;
    late final StreamController<void> changes;
    changes = StreamController<void>(
      onListen: () {
        void changed(PostgresChangePayload _) {
          if (!changes.isClosed) changes.add(null);
        }

        final inRoom = PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: column,
          value: value,
        );
        final opened = _client.channel('$_polls:$value:${++_opened}');
        for (final table in [_polls, _votes]) {
          for (final event in [
            PostgresChangeEvent.insert,
            PostgresChangeEvent.update,
          ]) {
            opened.onPostgresChanges(
              event: event,
              schema: 'public',
              table: table,
              filter: inRoom,
              callback: changed,
            );
          }
        }
        opened.onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: _votes,
          callback: changed,
        );
        channel = opened
          ..subscribe((status, _) {
            // Joined, or joined again: a vote may have landed meanwhile.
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
