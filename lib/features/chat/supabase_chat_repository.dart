import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'chat_message.dart';
import 'chat_repository.dart';
import 'chat_summary.dart';
import 'supabase_chat_changes.dart';

/// The chats on Supabase. An event's chat ([EventChatRoom]):
/// `event_messages` and `message_reactions` read straight through their
/// row-level security, the caller's own `reports.message_id`, and the
/// server functions `send_message`, `delete_message`, `report_message`,
/// `set_chat_muted`, `mark_chat_read` and `chat_summary` (Sprint 9's
/// migration), and `react_to_message` and `take_back_reaction` (chat
/// piece 1's). Messages and reactions are heard
/// live through Realtime (`SupabaseChatChanges`).
///
/// Every error is read by its SQLSTATE alone (`chatFailureKindForCode`);
/// no answer at all is `offline`. Nothing reads with `.maybeSingle()`,
/// which loses the code (see `SupabaseEventsRepository`).
///
/// A group's crew chat ([GroupChatRoom], Chat piece 2) has its own table
/// and functions, which arrive with piece 2's migration; until Part C
/// makes its calls, each method's crew chat branch is [_crewChat].
class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository(this._client)
    : _changes = SupabaseChatChanges(_client);

  final SupabaseClient _client;
  final SupabaseChatChanges _changes;

  static const _messages = 'event_messages';
  static const _reports = 'reports';
  static const _reactions = 'message_reactions';

  static const _messageColumns =
      'id, event_id, user_id, kind, body, client_id, reply_to_id, data, '
      'created_at';

  /// Newest first from `event_messages_event_id_created_at_idx`, cut at
  /// [before] by its moment and then its id, so messages sharing a moment
  /// never fall between two pages; turned round to oldest first.
  @override
  Future<List<ChatMessage>> messages(
    ChatRoom room, {
    ChatMessage? before,
    int limit = chatPageSize,
  }) => switch (room) {
    EventChatRoom(:final eventId) => _eventMessages(
      eventId,
      before: before,
      limit: limit,
    ),
    GroupChatRoom() => _crewChat(room),
  };

  Future<List<ChatMessage>> _eventMessages(
    String eventId, {
    required ChatMessage? before,
    required int limit,
  }) => _call(() async {
    var query = _client
        .from(_messages)
        .select(_messageColumns)
        .eq('event_id', eventId);
    if (before != null) query = query.or(olderThan(before));
    final rows = await query
        .order('created_at', ascending: false)
        .order('id', ascending: false)
        .limit(limit);
    return _withReactions([
      for (final row in rows.reversed) ChatMessage.fromRow(row),
    ]);
  });

  /// [page] with each message's reactions, read in one request for the
  /// whole page, oldest first; none is read for an empty page. A reaction
  /// this build doesn't know is left out.
  Future<List<ChatMessage>> _withReactions(List<ChatMessage> page) async {
    if (page.isEmpty) return page;
    final rows = await _client
        .from(_reactions)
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
      switch (room) {
        EventChatRoom() => _eventMessage(messageId),
        GroupChatRoom() => _crewChat(room),
      };

  Future<ChatMessage?> _eventMessage(String messageId) => _call(() async {
    final rows = await _client
        .from(_messages)
        .select(_messageColumns)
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
  }) => switch (room) {
    EventChatRoom(:final eventId) => _sendInEvent(
      eventId,
      clientId: clientId,
      body: body,
      replyToId: replyToId,
      mentions: mentions,
    ),
    GroupChatRoom() => _crewChat(room),
  };

  Future<ChatMessage> _sendInEvent(
    String eventId, {
    required String clientId,
    required String body,
    required String? replyToId,
    required List<String> mentions,
  }) => _call(() async {
    // A plain message makes today's call, which version 1.5 makes too.
    final row = await _client.rpc<Map<String, dynamic>>(
      'send_message',
      params: {
        'event_id': eventId,
        'client_id': clientId,
        'body': body,
        'reply_to_id': ?replyToId,
        if (mentions.isNotEmpty) 'mentions': mentions,
      },
    );
    return ChatMessage.fromRow(row);
  });

  @override
  Future<void> react(ChatRoom room, String messageId, ChatReaction reaction) =>
      switch (room) {
        EventChatRoom() => _call(
          () => _client.rpc<dynamic>(
            'react_to_message',
            params: {'message_id': messageId, 'reaction': reaction.wireName},
          ),
        ),
        GroupChatRoom() => _crewChat(room),
      };

  @override
  Future<void> takeBack(ChatRoom room, String messageId) => switch (room) {
    EventChatRoom() => _call(
      () => _client.rpc<void>(
        'take_back_reaction',
        params: {'message_id': messageId},
      ),
    ),
    GroupChatRoom() => _crewChat(room),
  };

  @override
  Future<List<ChatReactionBy>> whoReacted(ChatRoom room, String messageId) =>
      switch (room) {
        EventChatRoom() => _eventWhoReacted(messageId),
        GroupChatRoom() => _crewChat(room),
      };

  Future<List<ChatReactionBy>> _eventWhoReacted(String messageId) =>
      _call(() async {
        final rows = await _client
            .from(_reactions)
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
  Future<void> delete(ChatRoom room, String messageId) => switch (room) {
    EventChatRoom() => _call(
      () => _client.rpc<void>(
        'delete_message',
        params: {'message_id': messageId},
      ),
    ),
    GroupChatRoom() => _crewChat(room),
  };

  @override
  Future<void> report(ChatRoom room, String messageId) => switch (room) {
    EventChatRoom() => _call(
      () => _client.rpc<String>(
        'report_message',
        params: {'message_id': messageId},
      ),
    ),
    GroupChatRoom() => _crewChat(room),
  };

  @override
  Future<bool> setMuted(ChatRoom room, {required bool muted}) => switch (room) {
    EventChatRoom(:final eventId) => _call(
      () => _client.rpc<bool>(
        'set_chat_muted',
        params: {'event_id': eventId, 'muted': muted},
      ),
    ),
    GroupChatRoom() => _crewChat(room),
  };

  @override
  Future<DateTime?> markRead(ChatRoom room) => switch (room) {
    EventChatRoom(:final eventId) => _call(() async {
      final before = await _client.rpc<String?>(
        'mark_chat_read',
        params: {'event_id': eventId},
      );
      return before == null ? null : DateTime.parse(before).toUtc();
    }),
    GroupChatRoom() => _crewChat(room),
  };

  @override
  Future<ChatSummary> summary(ChatRoom room) => switch (room) {
    EventChatRoom(:final eventId) => _call(() async {
      final rows = await _client.rpc<List<dynamic>>(
        'chat_summary',
        params: {'event_id': eventId},
      );
      if (rows.isEmpty) return const ChatSummary.empty();
      return ChatSummary.fromRow(
        rows.first as Map<String, dynamic>,
        room: room,
      );
    }),
    GroupChatRoom() => _crewChat(room),
  };

  @override
  Stream<void> changes(ChatRoom room) => switch (room) {
    EventChatRoom(:final eventId) => _changes.forEvent(eventId),
    GroupChatRoom() => _crewChat(room),
  };

  @override
  Stream<ChatReactionChange> reactionChanges(ChatRoom room) => switch (room) {
    EventChatRoom(:final eventId) => _changes.reactionsFor(eventId),
    GroupChatRoom() => _crewChat(room),
  };

  /// Where a crew chat's calls go (Chat piece 2, Part C): `group_messages`
  /// and `group_message_reactions` read as the event chat's are, and
  /// `send_group_message`, `delete_group_message`, `report_group_message`,
  /// `react_to_group_message`, `take_back_group_reaction`,
  /// `set_group_chat_muted`, `mark_group_chat_read` and
  /// `group_chat_summary` in place of the event chat's functions. Until
  /// then nothing opens a crew chat, and a call for one is a mistake.
  static Never _crewChat(GroupChatRoom room) =>
      throw UnimplementedError('The crew chat calls arrive in Part C: $room');

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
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
