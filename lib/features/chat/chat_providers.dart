import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/chat_limits.dart';
import '../../core/config/limits_providers.dart';
import '../../core/state/no_retry.dart';
import 'chat_outbox.dart';
import 'chat_repository.dart';
import 'chat_summary.dart';
import 'chat_thread_copies.dart';
import 'shared_preferences_chat_outbox.dart';
import 'shared_preferences_chat_thread_copies.dart';
import 'supabase_chat_repository.dart';

/// Events' chats on the server (Sprint 9).
final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => SupabaseChatRepository(Supabase.instance.client),
);

/// The messages waiting to send, kept on the phone.
final chatOutboxProvider = Provider<ChatOutbox>(
  (ref) => const SharedPreferencesChatOutbox(),
);

/// Each chat's last thread read, kept on the phone for opening offline.
final chatThreadCopiesProvider = Provider<ChatThreadCopies>(
  (ref) => const SharedPreferencesChatThreadCopies(),
);

/// One event's chat seen from outside, by the event's id: the event
/// page's Chat card, and the chat screen's starting mute and New line.
/// Read again by invalidating it, after a change is heard or the chat is
/// read or muted.
final chatSummaryProvider = FutureProvider.autoDispose
    .family<ChatSummary, String>(
      (ref, eventId) => ref.watch(chatRepositoryProvider).summary(eventId),
      retry: noAutomaticRetry,
    );

/// Chat's limits, read once: a message's most characters and the days
/// until a chat clears. While they load, or if they couldn't be read, the
/// box has no maximum and the server still has the last word, and the
/// notice waits on them.
final chatLimitsProvider = FutureProvider<ChatLimits>(
  (ref) => ref.watch(limitsRepositoryProvider).chatLimits(),
  retry: noAutomaticRetry,
);
