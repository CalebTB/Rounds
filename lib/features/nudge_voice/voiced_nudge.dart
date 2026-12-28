import 'package:flutter/foundation.dart';

import '../../core/pushes/push_kind.dart';
import 'nudge_line.dart';
import 'nudge_voice.dart';

/// A nudge that was sent in Playful or Dry: which sentence its push had,
/// and the things in it that a bell row doesn't hold already. The voice was
/// written onto the nudge when it was made, so its row keeps it whatever
/// the group's voice is now (plus-plan.md, Decided 24).
@immutable
class VoicedNudge {
  const VoicedNudge({
    required this.voice,
    required this.line,
    this.note = '',
    this.label = '',
    this.label2 = '',
  });

  final NudgeVoice voice;
  final NudgeLine line;

  /// For [NudgeLine.payNote]: what the one cost was for.
  final String note;

  /// For the bring lines: the first thing that still needs someone, and
  /// the second.
  final String label;
  final String label2;

  /// Read from a row's [kind] and its `data`. Null for a Standard nudge,
  /// for a row that is no nudge, and for one missing what its sentence
  /// says: those read as they always did.
  static VoicedNudge? fromData(PushKind kind, Map<String, dynamic> data) {
    final voice = NudgeVoice.fromServer(data['voice']);
    if (voice == NudgeVoice.standard) return null;
    return switch (kind) {
      PushKind.rsvpNudge => VoicedNudge(voice: voice, line: NudgeLine.reply),
      PushKind.pollNudge => VoicedNudge(voice: voice, line: NudgeLine.vote),
      PushKind.santaNudge => VoicedNudge(voice: voice, line: NudgeLine.santa),
      PushKind.balanceNudge => VoicedNudge(
        voice: voice,
        line: NudgeLine.balance,
      ),
      PushKind.eventNudge => _event(voice, data),
      _ => null,
    };
  }

  /// An `event_nudge`'s sentence, picked from what it asks as `send-push`
  /// picks it (`nudge_words.ts`).
  static VoicedNudge? _event(NudgeVoice voice, Map<String, dynamic> data) {
    final asks = data['asks'];
    if (asks is! List<dynamic> || asks.isEmpty) return null;
    if (!asks.every(const ['answer', 'pay', 'bring'].contains)) return null;
    final answer = asks.contains('answer');
    final pay = asks.contains('pay');
    final bring = asks.contains('bring');
    final automatic = data['automatic'] == true;
    if (answer) {
      // Someone who hasn't answered is never asked to bring something.
      if (bring && !pay) return null;
      return VoicedNudge(
        voice: voice,
        line: switch ((pay, automatic)) {
          (true, true) => NudgeLine.autoAnswerAndPay,
          (true, false) => NudgeLine.answerAndPay,
          (false, true) => NudgeLine.autoAnswer,
          (false, false) => NudgeLine.answer,
        },
      );
    }
    if (pay && bring) {
      return VoicedNudge(
        voice: voice,
        line: automatic ? NudgeLine.autoPayAndBring : NudgeLine.payAndBring,
      );
    }
    if (pay) {
      if (automatic) return VoicedNudge(voice: voice, line: NudgeLine.autoPay);
      final note = _text(data['note']);
      return note == null
          ? VoicedNudge(voice: voice, line: NudgeLine.pay)
          : VoicedNudge(voice: voice, line: NudgeLine.payNote, note: note);
    }
    return _bring(voice, data['open_count'], data['labels']);
  }

  static VoicedNudge? _bring(NudgeVoice voice, Object? open, Object? labels) {
    if (open is! int || open < 1 || labels is! List<dynamic>) return null;
    final label = _text(labels.firstOrNull);
    final label2 = _text(labels.elementAtOrNull(1));
    if (label == null || (open > 1 && label2 == null)) return null;
    return VoicedNudge(
      voice: voice,
      line: switch (open) {
        1 => NudgeLine.bringOne,
        2 => NudgeLine.bringTwo,
        _ => NudgeLine.bringMore,
      },
      label: label,
      label2: open > 1 ? label2! : '',
    );
  }

  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value : null;

  @override
  bool operator ==(Object other) =>
      other is VoicedNudge &&
      other.voice == voice &&
      other.line == line &&
      other.note == note &&
      other.label == label &&
      other.label2 == label2;

  @override
  int get hashCode => Object.hash(voice, line, note, label, label2);

  @override
  String toString() => 'VoicedNudge(${voice.name}, ${line.name})';
}
