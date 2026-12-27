import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'chat_message.dart';
import 'chat_repository.dart';
import 'chat_summary.dart';
import 'supabase_chat_changes.dart';

/// The chats on Supabase, one room at a time, each through its own tables
/// and server functions ([_ChatNames]).
///
/// An event's chat ([EventChatRoom]): `event_messages` and
/// `message_reactions` read straight through their row-level security,
/// and the server functions `send_message`, `delete_message`,
/// `report_message`, `set_chat_muted`, `mark_chat_read` and `chat_summary`
/// (Sprint 9's migration), and `react_to_message` and `take_back_reaction`
/// (chat piece 1's). A reaction is one of the six names or one emoji
/// (limits-1).
///
/// A group's crew chat ([GroupChatRoom], Chat piece 2): `group_messages`
/// and `group_message_reactions`, read the same way, and
/// `send_group_message`, `delete_group_message`, `report_group_message`,
/// `react_to_group_message`, `take_back_group_reaction`,
/// `set_group_chat_muted`, `mark_group_chat_read` and
/// `group_chat_summary`, which take the same arguments with the group in
/// place of the event (the `crew_chat` migration).
///
/// The caller's own `reports.message_id` cover both chats. Messages and
/// reactions are heard live through Realtime (`SupabaseChatChanges`).
///
/// Every error is read by its SQLSTATE alone (`chatFailureKindForCode`);
/// no answer at all is `offline`. Nothing reads with `.maybeSingle()`,
/// which loses the code (see `SupabaseEventsRepository`).
class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository(this._client)
    : _changes = SupabaseChatChanges(_client);

  final SupabaseClient _client;
  final SupabaseChatChanges _changes;

  static const _reports = 'reports';

  /// The server's code for an emoji in a chat whose group has no Rounds+.
  static const _plusOnly = 'RD105';

  /// Newest first from the chat's `(room, created_at)` index, cut at
  /// [before] by its moment and then its id, so messages sharing a moment
  /// never fall between two pages; turned round to oldest first.
  @override
  Future<List<ChatMessage>> messages(
    ChatRoom room, {
    ChatMessage? before,
    int limit = chatPageSize,
  }) => _call(() async {
    final names = _ChatNames.of(room);
    var query = _client
        .from(names.messages)
        .select(names.messageColumns)
        .eq(names.roomColumn, _idOf(room));
    if (before != null) query = query.or(olderThan(before));
    final rows = await query
        .order('created_at', ascending: false)
        .order('id', ascending: false)
        .limit(limit);
    return _withReactions(names, [
      for (final row in rows.reversed) ChatMessage.fromRow(row),
    ]);
  });

  /// Oldest first from the same index, from [from] on: its moment and a
  /// later id, or a later moment.
  @override
  Future<List<ChatMessage>> messagesFrom(
    ChatRoom room,
    ChatMessage from, {
    int limit = chatPageSize,
  }) => _call(() async {
    final names = _ChatNames.of(room);
    final rows = await _client
        .from(names.messages)
        .select(names.messageColumns)
        .eq(names.roomColumn, _idOf(room))
        .or(fromOn(from))
        .order('created_at', ascending: true)
        .order('id', ascending: true)
        .limit(limit);
    return _withReactions(names, [
      for (final row in rows) ChatMessage.fromRow(row),
    ]);
  });

  /// [page] with each message's reactions, read in one request for the
  /// whole page, oldest first; none is read for an empty page. A reaction
  /// that is neither one of the six nor one emoji is left out.
  Future<List<ChatMessage>> _withReactions(
    _ChatNames names,
    List<ChatMessage> page,
  ) async {
    if (page.isEmpty) return page;
    final rows = await _client
        .from(names.reactions)
        .select('message_id, user_id, reaction')
        .inFilter('message_id', [for (final message in page) message.id])
        .order('created_at', ascending: true)
        .order('user_id', ascending: true);
    final byMessage = <String, Map<String, ChatReaction>>{};
    for (final row in rows) {
      final reaction = ChatReaction.fromWire(row['reaction']);
      if (reaction == null) continue;
      final given = byMessage[row['message_id'] as String] ??= {};
      given[row['user_id'] as String] = reaction;
    }
    return [
      for (final message in page)
        switch (byMessage[message.id]) {
          final given? => message.withReactions(ChatReactions(given)),
          null => message,
        },
    ];
  }

  @override
  Future<ChatMessage?> message(ChatRoom room, String messageId) =>
      _call(() async {
        final names = _ChatNames.of(room);
        final rows = await _client
            .from(names.messages)
            .select(names.messageColumns)
            .eq('id', messageId)
            .limit(1);
        return rows.isEmpty ? null : ChatMessage.fromRow(rows.first);
      });

  /// The PostgREST filter for messages sent before [message]: an earlier
  /// moment, or the same moment and a smaller id.
  @visibleForTesting
  static String olderThan(ChatMessage message) {
    final at = message.sentAt.toUtc().toIso8601String();
    final id = message.id;
    return 'created_at.lt."$at",and(created_at.eq."$at",id.lt."$id")';
  }

  /// The PostgREST filter for [message] and the messages sent after it: a
  /// later moment, or the same moment and its id or a greater one.
  @visibleForTesting
  static String fromOn(ChatMessage message) {
    final at = message.sentAt.toUtc().toIso8601String();
    final id = message.id;
    return 'created_at.gt."$at",and(created_at.eq."$at",id.gte."$id")';
  }

  @override
  Future<Set<String>> reportedMessageIds() => _call(() async {
    // The access rules show a person only their own reports.
    final rows = await _client
        .from(_reports)
        .select('message_id')
        .not('message_id', 'is', null);
    return {for (final row in rows) row['message_id'] as String};
  });

  @override
  Future<ChatMessage> send({
    required ChatRoom room,
    required String clientId,
    required String body,
    String? replyToId,
    List<String> mentions = const [],
  }) => _call(() async {
    // A plain message in an event's chat makes today's call, which version
    // 1.5 makes too.
    final row = await _client.rpc<Map<String, dynamic>>(
      _ChatNames.of(room).send,
      params: {
        ...room.toRow(),
        'client_id': clientId,
        'body': body,
        'reply_to_id': ?replyToId,
        if (mentions.isNotEmpty) 'mentions': mentions,
      },
    );
    return ChatMessage.fromRow(row);
  });

  /// The emoji itself is the reaction's name (limits-1). The server takes
  /// one only where the chat's group has Rounds+, and says RD105
  /// otherwise: [ChatPlusOnly].
  @override
  Future<void> react(ChatRoom room, String messageId, ChatReaction reaction) =>
      _call(() async {
        try {
          await _client.rpc<dynamic>(
            _ChatNames.of(room).react,
            params: {'message_id': messageId, 'reaction': reaction.wireName},
          );
        } on PostgrestException catch (error) {
          if (error.code == _plusOnly) throw const ChatPlusOnly();
          rethrow;
        }
      });

  @override
  Future<void> takeBack(ChatRoom room, String messageId) => _call(
    () => _client.rpc<void>(
      _ChatNames.of(room).takeBack,
      params: {'message_id': messageId},
    ),
  );

  @override
  Future<List<ChatReactionBy>> whoReacted(ChatRoom room, String messageId) =>
      _call(() async {
        final rows = await _client
            .from(_ChatNames.of(room).reactions)
            .select('user_id, reaction')
            .eq('message_id', messageId)
            .order('created_at', ascending: true)
            .order('user_id', ascending: true);
        return [
          for (final row in rows)
            if (ChatReaction.fromWire(row['reaction']) case final reaction?)
              (userId: row['user_id'] as String, reaction: reaction),
        ];
      });

  @override
  Future<void> delete(ChatRoom room, String messageId) => _call(
    () => _client.rpc<void>(
      _ChatNames.of(room).delete,
      params: {'message_id': messageId},
    ),
  );

  @override
  Future<void> report(ChatRoom room, String messageId) => _call(
    () => _client.rpc<String>(
      _ChatNames.of(room).report,
      params: {'message_id': messageId},
    ),
  );

  @override
  Future<bool> setMuted(ChatRoom room, {required bool muted}) => _call(
    () => _client.rpc<bool>(
      _ChatNames.of(room).setMuted,
      params: {...room.toRow(), 'muted': muted},
    ),
  );

  @override
  Future<DateTime?> markRead(ChatRoom room) => _call(() async {
    final before = await _client.rpc<String?>(
      _ChatNames.of(room).markRead,
      params: room.toRow(),
    );
    return before == null ? null : DateTime.parse(before).toUtc();
  });

  /// The chat's one summary row. An event's chat the caller can't see
  /// gives none, and reads as empty; a crew chat refuses a non-member
  /// (RD006, `notMember`).
  @override
  Future<ChatSummary> summary(ChatRoom room) => _call(() async {
    final rows = await _client.rpc<List<dynamic>>(
      _ChatNames.of(room).summary,
      params: room.toRow(),
    );
    if (rows.isEmpty) return const ChatSummary.empty();
    return ChatSummary.fromRow(rows.first as Map<String, dynamic>, room: room);
  });

  @override
  Stream<void> changes(ChatRoom room) => switch (room) {
    EventChatRoom(:final eventId) => _changes.forEvent(eventId),
    GroupChatRoom(:final groupId) => _changes.forGroup(groupId),
  };

  @override
  Stream<ChatReactionChange> reactionChanges(ChatRoom room) => switch (room) {
    EventChatRoom(:final eventId) => _changes.reactionsFor(eventId),
    GroupChatRoom(:final groupId) => _changes.reactionsForGroup(groupId),
  };

  /// The room's own id: its event's, or its group's.
  static String _idOf(ChatRoom room) => switch (room) {
    EventChatRoom(:final eventId) => eventId,
    GroupChatRoom(:final groupId) => groupId,
  };

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ChatFailure {
      // Already told apart, as [react] does an emoji without Rounds+.
      rethrow;
    } on PostgrestException catch (error) {
      throw ChatFailure(chatFailureKindForCode(error.code));
    } on FormatException {
      // An answer that can't be read.
      throw const ChatFailure(ChatFailureKind.refused);
    } on TypeError {
      throw const ChatFailure(ChatFailureKind.refused);
    } on Exception {
      // No answer: no connection, or the request failed on its way.
      throw const ChatFailure(ChatFailureKind.offline);
    }
  }
}

/// The names one kind of chat goes by on the server: its two tables, the
/// column naming its room, and its server functions. The repository is the
/// only code that knows them.
class _ChatNames {
  const _ChatNames({
    required this.messages,
    required this.reactions,
    required this.roomColumn,
    required this.send,
    required this.delete,
    required this.report,
    required this.react,
    required this.takeBack,
    required this.setMuted,
    required this.markRead,
    required this.summary,
  });

  /// An event's chat (Sprint 9, chat piece 1).
  static const event = _ChatNames(
    messages: 'event_messages',
    reactions: 'message_reactions',
    roomColumn: 'event_id',
    send: 'send_message',
    delete: 'delete_message',
    report: 'report_message',
    react: 'react_to_message',
    takeBack: 'take_back_reaction',
    setMuted: 'set_chat_muted',
    markRead: 'mark_chat_read',
    summary: 'chat_summary',
  );

  /// A group's crew chat (Chat piece 2).
  static const group = _ChatNames(
    messages: 'group_messages',
    reactions: 'group_message_reactions',
    roomColumn: 'group_id',
    send: 'send_group_message',
    delete: 'delete_group_message',
    report: 'report_group_message',
    react: 'react_to_group_message',
    takeBack: 'take_back_group_reaction',
    setMuted: 'set_group_chat_muted',
    markRead: 'mark_group_chat_read',
    summary: 'group_chat_summary',
  );

  static _ChatNames of(ChatRoom room) => switch (room) {
    EventChatRoom() => event,
    GroupChatRoom() => group,
  };

  final String messages;
  final String reactions;
  final String roomColumn;
  final String send;
  final String delete;
  final String report;
  final String react;
  final String takeBack;
  final String setMuted;
  final String markRead;
  final String summary;

  /// A message's columns, its room's among them.
  String get messageColumns =>
      'id, $roomColumn, user_id, kind, body, client_id, reply_to_id, data, '
      'created_at';
}
