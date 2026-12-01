import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/state/no_retry.dart';
import 'inbox_repository.dart';
import 'supabase_inbox_repository.dart';

/// What the bell and Notifications read the list through.
final inboxRepositoryProvider = Provider<InboxRepository>(
  (ref) => SupabaseInboxRepository(Supabase.instance.client),
);

/// How many rows came since the list was last opened: the bell's dot and
/// its label (TopBar README, "its accessibility label says how many").
///
/// Read when Home first shows the bell, and again on Home's pull down,
/// when the app comes back to the front, when a push arrives, and once
/// Notifications has marked the list seen. While it reads again it keeps
/// the count it had, so the dot doesn't blink.
final inboxNewCountProvider = FutureProvider.autoDispose<int>(
  (ref) => ref.watch(inboxRepositoryProvider).newCount(),
  retry: noAutomaticRetry,
);
