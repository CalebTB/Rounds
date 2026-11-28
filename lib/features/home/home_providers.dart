import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/state/no_retry.dart';
import '../../core/theme/theme.dart';
import '../crew/crew_group.dart';
import '../crew/crew_providers.dart';

/// The signed-in person's group as Home shows it, by the group's id.
///
/// It is the crew's own read (`crewGroupProvider`), so a pull down on Crew
/// shows here too, given up on after `LoadingTiming.giveUpAfter` (Loading
/// README, "After 10 seconds of loading, switch to the error state with a
/// way to retry").
///
/// Refresh or retry `crewGroupProvider(id)`, and this follows. While that
/// runs, and after it fails, `.value` is still what was on screen.
final homeGroupProvider = FutureProvider.autoDispose.family<CrewGroup, String>(
  (ref, groupId) => ref
      .watch(crewGroupProvider(groupId).future)
      .timeout(LoadingTiming.giveUpAfter),
  retry: noAutomaticRetry,
);
