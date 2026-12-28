import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/group_limits_providers.dart';
import '../../core/theme/timing.dart';
import '../crew/crew_providers.dart';
import 'nudge_voice.dart';
import 'nudge_voice_providers.dart';
import 'nudge_voice_repository.dart';

/// One group's nudge voice (`nudgeVoiceProvider`), and picking it.
class NudgeVoiceController extends AsyncNotifier<NudgeVoice> {
  NudgeVoiceController(this.groupId);

  final String groupId;

  /// What the server has, as far as this phone knows.
  NudgeVoice? _saved;

  /// The last voice tapped since the server was last asked, or what a pick
  /// that failed went back to.
  NudgeVoice? _picked;

  /// Whether [pick] is saving.
  bool _saving = false;

  @override
  Future<NudgeVoice> build() async {
    if (!_saving) _picked = null;
    final voice = await ref
        .watch(nudgeVoiceRepositoryProvider)
        .voice(groupId)
        .timeout(LoadingTiming.giveUpAfter);
    // Tapped while the server was asked: the tap is newer than the answer.
    if (_picked case final picked?) return picked;
    _saved = voice;
    return voice;
  }

  /// Words the group's nudges in [voice]. It shows at once and saves; when
  /// it can't be saved the last one that was comes back.
  ///
  /// Returns the voice that couldn't be saved, or null. One save runs at a
  /// time: a tap during it shows at once and is saved after it, by the call
  /// that is running, so the last tap is the one that stays.
  Future<NudgeVoice?> pick(NudgeVoice voice) async {
    if (state.value == voice) return null;
    _picked = voice;
    state = AsyncData(voice);
    if (_saving) return null;
    _saving = true;
    // Read before the wait, as the screens may have gone by then.
    final repository = ref.read(nudgeVoiceRepositoryProvider);
    try {
      while (_picked != _saved) {
        final next = _picked!;
        try {
          await repository
              .setVoice(groupId, next)
              .timeout(LoadingTiming.giveUpAfter);
          _saved = next;
        } on Exception catch (error) {
          // Another was tapped meanwhile: that one gets its own try.
          if (_picked != next) continue;
          _goBack(error);
          return next;
        }
      }
      return null;
    } finally {
      _saving = false;
    }
  }

  void _goBack(Exception error) {
    _picked = _saved;
    if (!ref.mounted) return;
    if (_saved case final saved?) state = AsyncData(saved);
    if (error case NudgeVoiceFailure(kind: NudgeVoiceFailureKind.notYours)) {
      // Rounds+ has ended or the group has a new owner. Asked again, the
      // page and the row leave by themselves.
      ref
        ..invalidate(liveGroupLimitsProvider(groupId))
        ..invalidate(crewGroupProvider(groupId));
    }
  }
}
