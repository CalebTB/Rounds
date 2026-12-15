import 'package:supabase_flutter/supabase_flutter.dart';

import '../chat/chat_room.dart';
import 'chat_poll.dart';
import 'chat_poll_failure.dart';
import 'chat_poll_repository.dart';
import 'supabase_chat_poll_changes.dart';

/// The polls in `chat_polls`, their choices in `chat_poll_choices` and
/// their votes in `chat_poll_votes`, read under their select policies, and
/// the server functions `start_chat_poll`, `vote_in_chat_poll` and
/// `close_chat_poll` (Chat piece 2, Part A).
///
/// Reads are lists of at most one row, never `.maybeSingle()`, so an
/// error keeps its own code.
class SupabaseChatPollRepository implements ChatPollRepository {
  SupabaseChatPollRepository(this._client)
    : _changes = SupabaseChatPollChanges(_client);

  final SupabaseClient _client;
  final SupabaseChatPollChanges _changes;

  static const _polls = 'chat_polls';
  static const _choices = 'chat_poll_choices';
  static const _votes = 'chat_poll_votes';

  @override
  Future<String> start({
    required ChatRoom room,
    required String clientId,
    required String question,
    required List<String> choices,
    required bool many,
  }) => _call(() async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'start_chat_poll',
      params: {
        'client_id': clientId,
        'question': question,
        'choices': choices,
        'many': many,
        'event_id': room.eventId,
        'group_id': room.groupId,
      },
    );
    return row['id'] as String;
  });

  @override
  Future<ChatPoll> poll(String pollId) => _call(() async {
    final rows = await _client
        .from(_polls)
        .select('id, asker_id, question, many, closed_at')
        .eq('id', pollId)
        .limit(1);
    if (rows.isEmpty) {
      throw const ChatPollFailure(ChatPollProblem.notFound);
    }
    final choices = await _client
        .from(_choices)
        .select('id, label')
        .eq('poll_id', pollId)
        .order('position', ascending: true);
    final votes = await _client
        .from(_votes)
        .select('choice_id, user_id')
        .eq('poll_id', pollId)
        .order('created_at', ascending: true)
        .order('id', ascending: true);
    return ChatPoll.fromRows(rows.single, choices, votes);
  });

  @override
  Future<bool> vote(String choiceId) => _call(
    () =>
        _client.rpc<bool>('vote_in_chat_poll', params: {'choice_id': choiceId}),
  );

  @override
  Future<void> close(String pollId) => _call(
    () => _client.rpc<void>('close_chat_poll', params: {'poll_id': pollId}),
  );

  @override
  Stream<void> changes(ChatRoom room) => _changes.forRoom(room);

  /// Runs a request, and turns its error into a [ChatPollFailure] by the
  /// error's code alone. No answer at all, or one that can't be read, is
  /// the server not reached.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ChatPollFailure {
      rethrow;
    } on PostgrestException catch (error) {
      throw ChatPollFailure(chatPollProblemForCode(error.code));
    } on Exception {
      throw const ChatPollFailure(ChatPollProblem.unreachable);
    } on TypeError {
      throw const ChatPollFailure(ChatPollProblem.unreachable);
    }
  }
}
