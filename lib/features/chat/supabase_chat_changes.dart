import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'chat_reaction.dart';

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
///
/// Reactions are heard on `message_reactions` (chat piece 1's migration,
/// published with its whole row) on a channel of their own
/// ([reactionsFor]), each carrying what changed, so the thread changes the
/// one message in place rather than reading again.
class SupabaseChatChanges {
  SupabaseChatChanges(this._client);

  final SupabaseClient _client;

  static const _table = 'event_messages';
  static const _reactions = 'message_reactions';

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

  /// Each reaction given, swapped or taken back in the event's chat. A
  /// give is an insert and a swap an update, both heard for the one event.
  /// A take-back is a delete, which carries only the row's key (message
  /// and person), so it can't be filtered by event: every one heard is
  /// passed on, and the thread leaves out those for messages it doesn't
  /// hold. It doesn't signal joins: the messages' channel ([forEvent])
  /// does, and the newest page read then brings its reactions.
  Stream<ChatReactionChange> reactionsFor(String eventId) {
    RealtimeChannel? channel;
    late final StreamController<ChatReactionChange> changes;
    changes = StreamController<ChatReactionChange>(
      onListen: () {
        void heard(PostgresChangePayload payload) {
          final change = reactionChangeOf(payload);
          if (change != null && !changes.isClosed) changes.add(change);
        }

        final byEvent = PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'event_id',
          value: eventId,
        );
        channel = _client.channel('$_reactions:$eventId:${++_opened}')
          ..onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: _reactions,
            filter: byEvent,
            callback: heard,
          )
          ..onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: _reactions,
            filter: byEvent,
            callback: heard,
          )
          ..onPostgresChanges(
            event: PostgresChangeEvent.delete,
            schema: 'public',
            table: _reactions,
            callback: heard,
          )
          ..subscribe();
      },
      onCancel: () async {
        final open = channel;
        channel = null;
        if (open != null) await _client.removeChannel(open);
      },
    );
    return changes.stream;
  }

  /// The change a `message_reactions` payload says: the new row for an
  /// insert or an update, the old row's key for a delete. Null for one it
  /// can't read, or a reaction this build doesn't know, which is left out.
  static ChatReactionChange? reactionChangeOf(PostgresChangePayload payload) {
    final deleted = payload.eventType == PostgresChangeEvent.delete;
    final row = deleted ? payload.oldRecord : payload.newRecord;
    final messageId = row['message_id'];
    final userId = row['user_id'];
    if (messageId is! String || userId is! String) return null;
    final reaction = deleted ? null : ChatReaction.fromWire(row['reaction']);
    if (!deleted && reaction == null) return null;
    return ChatReactionChange(
      messageId: messageId,
      userId: userId,
      reaction: reaction,
    );
  }
}
