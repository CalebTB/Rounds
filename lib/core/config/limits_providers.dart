import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../state/no_retry.dart';
import 'event_limits.dart';
import 'limits_repository.dart';
import 'name_limits.dart';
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
