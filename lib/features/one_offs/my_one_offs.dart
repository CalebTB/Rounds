import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/no_retry.dart';
import '../../core/theme/timing.dart';
import 'one_off.dart';
import 'one_offs_providers.dart';

/// The signed-in person's one-offs, by title, for the group selector
/// (Sprint 17). Empty while nobody is signed in. Read again whenever the
/// one-off they are inside changes: one picked, or one left.
class MyOneOffs extends AsyncNotifier<List<OneOff>> {
  @override
  Future<List<OneOff>> build() async {
    final person = ref.watch(currentPersonProvider);
    if (person == null) return const [];
    ref.watch(currentOneOffIdProvider);
    return ref
        .watch(oneOffsRepositoryProvider)
        .myOneOffs()
        .timeout(LoadingTiming.giveUpAfter);
  }

  /// The one-off with [eventId], or null when it isn't one of theirs or
  /// the list isn't in.
  OneOff? of(String eventId) {
    for (final one in state.value ?? const <OneOff>[]) {
      if (one.eventId == eventId) return one;
    }
    return null;
  }

  /// Mutes or unmutes the one-off's pushes. The switch moves at once and
  /// moves back if the server refuses or can't be reached, which throws.
  Future<void> setMuted(String eventId, bool muted) async {
    final before = state.value;
    if (before != null) {
      state = AsyncData([
        for (final one in before)
          one.eventId == eventId ? one.withMuted(muted) : one,
      ]);
    }
    try {
      await ref
          .read(oneOffsRepositoryProvider)
          .setMuted(eventId, muted)
          .timeout(LoadingTiming.giveUpAfter);
    } catch (_) {
      if (ref.mounted && before != null) state = AsyncData(before);
      rethrow;
    }
  }

  /// Leaves the one-off: throws when the server refuses or can't be
  /// reached. Once it lands the app is out of it (`SetupGate.oneOffLeft`):
  /// in the selected group, or on Join or start a group with none.
  Future<void> leave(String eventId) async {
    await ref
        .read(oneOffsRepositoryProvider)
        .leave(eventId)
        .timeout(LoadingTiming.giveUpAfter);
    if (!ref.mounted) return;
    final before = state.value;
    if (before != null) {
      state = AsyncData([
        for (final one in before)
          if (one.eventId != eventId) one,
      ]);
    }
    ref.read(setupGateProvider.notifier).oneOffLeft(eventId);
  }
}

final myOneOffsProvider =
    AsyncNotifierProvider.autoDispose<MyOneOffs, List<OneOff>>(
      MyOneOffs.new,
      retry: noAutomaticRetry,
    );
