import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/chat_limits.dart';
import '../../core/config/limits_providers.dart';
import '../../core/state/no_retry.dart';
import 'chat_outbox.dart';
import 'chat_repository.dart';
import 'chat_room.dart';
import 'chat_summary.dart';
import 'chat_thread_copies.dart';
import 'shared_preferences_chat_outbox.dart';
import 'shared_preferences_chat_thread_copies.dart';
import 'supabase_chat_repository.dart';

/// The chats on the server: events' (Sprint 9) and groups' crew chats
/// (Chat piece 2).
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

/// One chat seen from outside, by its room: the event page's Chat card,
/// and the chat screen's starting mute and New line.
/// Read again by invalidating it, after a change is heard or the chat is
/// read or muted.
final chatSummaryProvider = FutureProvider.autoDispose
    .family<ChatSummary, ChatRoom>(
      (ref, room) => ref.watch(chatRepositoryProvider).summary(room),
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

/// How many days a crew chat keeps a message after it was sent in a group
/// without Rounds+ (`crew_chat_keep_days`, a year), read once, for when
/// the phone's copy of a crew chat clears (`ChatThreadController`). While
/// it loads, or if it couldn't be read, the copy says no clearing moment.
///
/// What one group's crew chat keeps is in its limits
/// (`groupLimitsProvider`, `GroupLimits.crewChat`): a group with Rounds+
/// keeps every message, and one whose Rounds+ ended has some locked. This
/// is the year the copy of a kept chat goes by, and what a crew chat goes
/// by until its group's limits are read.
final crewChatKeepDaysProvider = FutureProvider<int>(
  (ref) => ref.watch(limitsRepositoryProvider).crewChatKeepDays(),
  retry: noAutomaticRetry,
);
