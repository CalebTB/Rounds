import 'nudge_voice.dart';

/// A group's nudge voice on the server (plus-2). Every call that doesn't
/// work throws a [NudgeVoiceFailure].
abstract interface class NudgeVoiceRepository {
  /// The voice [groupId]'s nudges are worded in now: Standard for a group
  /// without Rounds+, whatever its owner picked.
  Future<NudgeVoice> voice(String groupId);

  /// Words [groupId]'s nudges in [voice] from now on. Its owner's alone to
  /// say, and only while the group has Rounds+.
  Future<void> setVoice(String groupId, NudgeVoice voice);
}

/// Why something about a group's nudge voice didn't work.
enum NudgeVoiceFailureKind {
  /// The voice isn't this person's to pick any more: the group's Rounds+
  /// has ended (RD105), someone else owns it (RD021), or they aren't in it
  /// (RD006) or signed in (RD001).
  notYours,

  /// No answer from the server, or a refusal for any other reason.
  failed,
}

class NudgeVoiceFailure implements Exception {
  const NudgeVoiceFailure(this.kind);

  final NudgeVoiceFailureKind kind;

  @override
  String toString() => 'NudgeVoiceFailure(${kind.name})';
}
