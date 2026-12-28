import 'dart:async';

import 'package:rounds/features/nudge_voice/nudge_voice.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_repository.dart';

/// The groups' nudge voices in memory, as the server gives them: Standard
/// for every group but those in [byGroup].
///
/// It records every read in [reads] and every pick in [picks]. With
/// [readFailure] or [failure] set a read or a pick throws it; while [hold]
/// is set a pick waits on it.
class FakeNudgeVoiceRepository implements NudgeVoiceRepository {
  final byGroup = <String, NudgeVoice>{};
  NudgeVoiceFailure? readFailure;
  NudgeVoiceFailure? failure;
  Completer<void>? hold;

  final reads = <String>[];
  final picks = <({String groupId, NudgeVoice voice})>[];

  @override
  Future<NudgeVoice> voice(String groupId) async {
    reads.add(groupId);
    final thrown = readFailure;
    if (thrown != null) throw thrown;
    return byGroup[groupId] ?? NudgeVoice.standard;
  }

  @override
  Future<void> setVoice(String groupId, NudgeVoice voice) async {
    picks.add((groupId: groupId, voice: voice));
    await hold?.future;
    final thrown = failure;
    if (thrown != null) throw thrown;
    byGroup[groupId] = voice;
  }
}
