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
///
/// A crew chat (Chat piece 2) is heard the same way on `group_messages`
/// ([forGroup]) and `group_message_reactions` ([reactionsForGroup]),
/// filtered by `group_id`. A crew reaction's row has its own id as its key
/// (the `crew_chat` migration), so a take-back reaches every listener with
/// that id alone, naming no message and no person: [forGroup] hears it as
/// "read again", and never counts anyone from it.
class SupabaseChatChanges {
  SupabaseChatChanges(this._client);

  final SupabaseClient _client;

  static const _table = 'event_messages';
  static const _reactions = 'message_reactions';
  static const _groupTable = 'group_messages';
  static const _groupReactions = 'group_message_reactions';

  /// Each channel's own topic, so two listeners never share one.
  static var _opened = 0;

  Stream<void> forEvent(String eventId) =>
      _messages(table: _table, column: 'event_id', id: eventId);

  /// A crew chat's messages as they come and go, as [forEvent] hears an
  /// event's, and every reaction taken back in any crew chat, which
  /// arrives with its row's id alone: the thread reads again rather than
  /// guess whose it was.
  Stream<void> forGroup(String groupId) => _messages(
    table: _groupTable,
    column: 'group_id',
    id: groupId,
    alsoDeletesOf: _groupReactions,
  );

  /// Inserts into [table] for the room whose [column] is [id], and every
  /// delete heard on [table] and on [alsoDeletesOf], each as one signal.
  Stream<void> _messages({
    required String table,
    required String column,
    required String id,
    String? alsoDeletesOf,
  }) {
    RealtimeChannel? channel;
    late final StreamController<void> changes;
    changes = StreamController<void>(
      onListen: () {
        void changed(PostgresChangePayload _) {
          if (!changes.isClosed) changes.add(null);
        }

        final opened = _client.channel('$table:$id:${++_opened}')
          ..onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: table,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: column,
              value: id,
            ),
            callback: changed,
          )
          ..onPostgresChanges(
            event: PostgresChangeEvent.delete,
            schema: 'public',
            table: table,
            callback: changed,
          );
        if (alsoDeletesOf != null) {
          opened.onPostgresChanges(
            event: PostgresChangeEvent.delete,
            schema: 'public',
            table: alsoDeletesOf,
            callback: changed,
          );
        }
        channel = opened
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
  Stream<ChatReactionChange> reactionsFor(String eventId) => _reactionsOf(
    table: _reactions,
    column: 'event_id',
    id: eventId,
    hearDeletes: true,
  );

  /// Each reaction given or swapped in a crew chat, heard for the one
  /// group. A take-back carries only its row's id, so it is heard by
  /// [forGroup] instead, as a read again.
  Stream<ChatReactionChange> reactionsForGroup(String groupId) => _reactionsOf(
    table: _groupReactions,
    column: 'group_id',
    id: groupId,
    hearDeletes: false,
  );

  Stream<ChatReactionChange> _reactionsOf({
    required String table,
    required String column,
    required String id,
    required bool hearDeletes,
  }) {
    RealtimeChannel? channel;
    late final StreamController<ChatReactionChange> changes;
    changes = StreamController<ChatReactionChange>(
      onListen: () {
        void heard(PostgresChangePayload payload) {
          final change = reactionChangeOf(payload);
          if (change != null && !changes.isClosed) changes.add(change);
        }

        final byRoom = PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: column,
          value: id,
        );
        final opened = _client.channel('$table:$id:${++_opened}')
          ..onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: table,
            filter: byRoom,
            callback: heard,
          )
          ..onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: table,
            filter: byRoom,
            callback: heard,
          );
        if (hearDeletes) {
          opened.onPostgresChanges(
            event: PostgresChangeEvent.delete,
            schema: 'public',
            table: table,
            callback: heard,
          );
        }
        channel = opened..subscribe();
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
  /// can't read, or a reaction that is neither one of the six nor one
  /// emoji, which is left out.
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
