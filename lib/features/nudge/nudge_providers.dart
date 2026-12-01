import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/state/no_retry.dart';
import 'nudge_kind.dart';
import 'nudge_repository.dart';
import 'supabase_nudge_repository.dart';

/// One event's nudges of one kind: the event's id and what they're about.
typedef NudgeTopic = (String eventId, NudgeKind kind);

/// What the host's Nudge buttons send and read through.
final nudgeRepositoryProvider = Provider<NudgeRepository>(
  (ref) => SupabaseNudgeRepository(
    Supabase.instance.client,
    ref.watch(clockProvider),
  ),
);

/// Who the signed-in host nudged about a [NudgeTopic] in the last 24
/// hours, by their ids: whose Nudge shows "Nudged". Nobody while signed
/// out.
///
/// Read it only where Nudge shows, for the host. A failed read leaves
/// every Nudge ready: the server still refuses a second one in a day.
final nudgedRecentlyProvider = FutureProvider.autoDispose
    .family<Set<String>, NudgeTopic>((ref, topic) {
      final personId = ref.watch(
        currentPersonProvider.select((person) => person?.id),
      );
      if (personId == null) return const <String>{};
      return ref
          .watch(nudgeRepositoryProvider)
          .nudgedRecently(topic.$1, topic.$2);
    }, retry: noAutomaticRetry);
