import 'package:supabase_flutter/supabase_flutter.dart';

import 'nudge_voice.dart';
import 'nudge_voice_repository.dart';

/// The server functions `nudge_voice` and `set_nudge_voice` (plus-2 Part
/// A1). Only a refusal's code is read, never its message.
class SupabaseNudgeVoiceRepository implements NudgeVoiceRepository {
  SupabaseNudgeVoiceRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<NudgeVoice> voice(String groupId) => _call(
    () async => NudgeVoice.fromServer(
      await _client.rpc<String>('nudge_voice', params: {'group_id': groupId}),
    ),
  );

  @override
  Future<void> setVoice(String groupId, NudgeVoice voice) => _call(
    () => _client.rpc<void>(
      'set_nudge_voice',
      params: {'group_id': groupId, 'voice': voice.serverName},
    ),
  );

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on Exception catch (error) {
      throw NudgeVoiceFailure(switch (error) {
        PostgrestException(code: 'RD001' || 'RD006' || 'RD021' || 'RD105') =>
          NudgeVoiceFailureKind.notYours,
        _ => NudgeVoiceFailureKind.failed,
      });
    }
  }
}
