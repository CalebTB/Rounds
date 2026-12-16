import 'package:supabase_flutter/supabase_flutter.dart';

import '../chat/chat_line.dart';
import 'chat_plan_failure.dart';
import 'chat_plan_repository.dart';

/// Part A's server functions `bring_from_message` and
/// `mark_made_from_message` (Chat piece 4), with the arguments Part G's
/// note agrees, and `mark_made_in_crew_chat` for the crew chat's +.
class SupabaseChatPlanRepository implements ChatPlanRepository {
  SupabaseChatPlanRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<String> bringFromMessage({
    required String messageId,
    required String label,
    required bool bringIt,
  }) => _call(
    () => _client.rpc<String>(
      'bring_from_message',
      params: {'message_id': messageId, 'label': label, 'bring_it': bringIt},
    ),
  );

  @override
  Future<String> markMadeFromMessage({
    required String messageId,
    required ChatMade made,
    required String madeId,
  }) {
    final kind = made.madeKind;
    if (kind == null) {
      throw ArgumentError.value(made, 'made', 'bring_from_message writes it');
    }
    return _call(
      () => _client.rpc<String>(
        'mark_made_from_message',
        params: {'message_id': messageId, 'made_kind': kind, 'made_id': madeId},
      ),
    );
  }

  @override
  Future<String> markMadeInCrewChat({
    required String groupId,
    required ChatMade made,
    required String madeId,
  }) {
    final kind = made.madeKind;
    if (made != ChatMade.event && made != ChatMade.poll || kind == null) {
      throw ArgumentError.value(made, 'made', 'only an event or a date poll');
    }
    return _call(
      () => _client.rpc<String>(
        'mark_made_in_crew_chat',
        params: {'group_id': groupId, 'made_kind': kind, 'made_id': madeId},
      ),
    );
  }

  /// Runs a request, and turns its error into a [ChatPlanFailure] by the
  /// error's code alone. No answer at all, or one that can't be read, is
  /// the server not reached.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on PostgrestException catch (error) {
      throw ChatPlanFailure(chatPlanProblemForCode(error.code));
    } on Exception {
      throw const ChatPlanFailure(ChatPlanProblem.unreachable);
    } on TypeError {
      throw const ChatPlanFailure(ChatPlanProblem.unreachable);
    }
  }
}
