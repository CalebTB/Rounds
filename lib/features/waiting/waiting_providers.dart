import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/state/no_retry.dart';
import 'event_waiting.dart';
import 'supabase_waiting_repository.dart';
import 'waiting_repository.dart';

/// Where Who hasn't reads and Nudge all sends.
final waitingRepositoryProvider = Provider<WaitingRepository>(
  (ref) => SupabaseWaitingRepository(Supabase.instance.client),
);

/// Who the signed-in host is waiting on for one event, by its id: Who
/// hasn't's lists, and the count on Who's coming's "Waiting on 4". Read it
/// only for the event's host; anyone else is refused. Read again for
/// whoever signs in next, and whenever Who hasn't is pulled down or
/// nudged.
final eventWaitingProvider = FutureProvider.autoDispose
    .family<EventWaiting, String>((ref, eventId) {
      ref.watch(currentPersonProvider.select((person) => person?.id));
      return ref.watch(waitingRepositoryProvider).read(eventId);
    }, retry: noAutomaticRetry);
