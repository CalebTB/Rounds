import 'package:supabase_flutter/supabase_flutter.dart';

import 'chat_message.dart';
import 'chat_repository.dart';
import 'chat_summary.dart';
import 'supabase_chat_changes.dart';

/// Events' chats on Supabase: `event_messages` read straight through its
/// row-level security, the caller's own `reports.message_id`, and the
/// server functions `send_message`, `delete_message`, `report_message`,
/// `set_chat_muted`, `mark_chat_read` and `chat_summary` (Sprint 9's
/// migration). Messages are heard live through Realtime
/// (`SupabaseChatChanges`).
///
/// Every error is read by its SQLSTATE alone (`chatFailureKindForCode`);
/// no answer at all is `offline`. Nothing reads with `.maybeSingle()`,
/// which loses the code (see `SupabaseEventsRepository`).
class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository(this._client)
    : _changes = SupabaseChatChanges(_client);

  final SupabaseClient _client;
  final SupabaseChatChanges _changes;

  static const _messages = 'event_messages';
  static const _reports = 'reports';

  static const _messageColumns =
      'id, event_id, user_id, kind, body, client_id, data, created_at';

  @override
  Future<List<ChatMessage>> messages(String eventId) => _call(() async {
    final rows = await _client
        .from(_messages)
        .select(_messageColumns)
        .eq('event_id', eventId)
        .order('created_at', ascending: true)
        .order('id', ascending: true);
    return [for (final row in rows) ChatMessage.fromRow(row)];
  });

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
    required String eventId,
    required String clientId,
    required String body,
  }) => _call(() async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'send_message',
      params: {'event_id': eventId, 'client_id': clientId, 'body': body},
    );
    return ChatMessage.fromRow(row);
  });

  @override
  Future<void> delete(String messageId) => _call(
    () =>
        _client.rpc<void>('delete_message', params: {'message_id': messageId}),
  );

  @override
  Future<void> report(String messageId) => _call(
    () => _client.rpc<String>(
      'report_message',
      params: {'message_id': messageId},
    ),
  );

  @override
  Future<bool> setMuted(String eventId, {required bool muted}) => _call(
    () => _client.rpc<bool>(
      'set_chat_muted',
      params: {'event_id': eventId, 'muted': muted},
    ),
  );

  @override
  Future<DateTime?> markRead(String eventId) => _call(() async {
    final before = await _client.rpc<String?>(
      'mark_chat_read',
      params: {'event_id': eventId},
    );
    return before == null ? null : DateTime.parse(before).toUtc();
  });

  @override
  Future<ChatSummary> summary(String eventId) => _call(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'chat_summary',
      params: {'event_id': eventId},
    );
    if (rows.isEmpty) return const ChatSummary.empty();
    return ChatSummary.fromRow(
      rows.first as Map<String, dynamic>,
      eventId: eventId,
    );
  });

  @override
  Stream<void> changes(String eventId) => _changes.forEvent(eventId);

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
