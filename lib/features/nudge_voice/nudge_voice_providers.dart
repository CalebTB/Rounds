import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/state/no_retry.dart';
import 'nudge_voice.dart';
import 'nudge_voice_controller.dart';
import 'nudge_voice_repository.dart';
import 'supabase_nudge_voice_repository.dart';

final nudgeVoiceRepositoryProvider = Provider<NudgeVoiceRepository>(
  (ref) => SupabaseNudgeVoiceRepository(Supabase.instance.client),
);

/// The voice one group's nudges are worded in, by the group's id. The row
/// in Group settings and the page it opens read the same one, so a pick
/// shows on both.
///
/// Read it only for a group that has Rounds+: a free group asks nothing.
/// It is let go once nothing shows it, so it is read again the next time,
/// and when Rounds+ comes back.
final nudgeVoiceProvider = AsyncNotifierProvider.autoDispose
    .family<NudgeVoiceController, NudgeVoice, String>(
      NudgeVoiceController.new,
      retry: noAutomaticRetry,
    );
