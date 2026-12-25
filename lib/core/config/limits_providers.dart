import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../state/no_retry.dart';
import 'bring_limits.dart';
import 'chat_poll_limits.dart';
import 'event_limits.dart';
import 'limits_repository.dart';
import 'money_limits.dart';
import 'name_limits.dart';
import 'poll_limits.dart';
import 'santa_limits.dart';
import 'supabase_limits_repository.dart';

final limitsRepositoryProvider = Provider<LimitsRepository>(
  (ref) => SupabaseLimitsRepository(Supabase.instance.client),
);

/// The name limits, read once. While they load, or if they couldn't be
/// read, a field has no maximum and the server still has the last word.
final nameLimitsProvider = FutureProvider<NameLimits>(
  (ref) => ref.watch(limitsRepositoryProvider).nameLimits(),
  retry: noAutomaticRetry,
);

/// The event limits, for Create event and Edit event, read once. While they
/// load, or if they couldn't be read, a field has no maximum and the server
/// still has the last word.
final eventLimitsProvider = FutureProvider<EventLimits>(
  (ref) => ref.watch(limitsRepositoryProvider).eventLimits(),
  retry: noAutomaticRetry,
);

/// Secret Santa's limits, for its screen, read once: the fewest people a
/// draw takes, the largest gift limit and the wish list's, which birthday
/// wishlists and a chip-in's gift link share. While they load,
/// or if they couldn't be read, a field has no maximum and the server
/// still has the last word.
final santaLimitsProvider = FutureProvider<SantaLimits>(
  (ref) => ref.watch(limitsRepositoryProvider).santaLimits(),
  retry: noAutomaticRetry,
);

/// A date poll's fewest and most days, for Start a poll, read once (Sprint
/// 7). While they load, or if they couldn't be read, Send poll waits on
/// them; the server still has the last word.
final pollLimitsProvider = FutureProvider<PollLimits>(
  (ref) => ref.watch(limitsRepositoryProvider).pollLimits(),
  retry: noAutomaticRetry,
);

/// A chat poll's limits, for New poll, read once (Chat piece 2): the most
/// choices and a choice's longest label. While they load, or if they
/// couldn't be read, New poll offers Add a choice with no maximum and the
/// server still has the last word.
final chatPollLimitsProvider = FutureProvider<ChatPollLimits>(
  (ref) => ref.watch(limitsRepositoryProvider).chatPollLimits(),
  retry: noAutomaticRetry,
);

/// Money's limits, for Add expense and the pay links, read once (Sprint
/// 10): the largest cost, what it was for's most characters and a pay
/// link's. While they load, or if they couldn't be read, a field has no
/// maximum and the server still has the last word.
final moneyLimitsProvider = FutureProvider<MoneyLimits>(
  (ref) => ref.watch(limitsRepositoryProvider).moneyLimits(),
  retry: noAutomaticRetry,
);

/// The bring list's limits, for its Add field, read once (Sprint 12): a
/// thing's longest name and the most things a list holds. While they load,
/// or if they couldn't be read, the field has no maximum and the server
/// still has the last word.
final bringLimitsProvider = FutureProvider<BringLimits>(
  (ref) => ref.watch(limitsRepositoryProvider).bringLimits(),
  retry: noAutomaticRetry,
);
