import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/state/no_retry.dart';
import 'blocks_repository.dart';
import 'reports_repository.dart';
import 'supabase_blocks_repository.dart';
import 'supabase_reports_repository.dart';

final blocksRepositoryProvider = Provider<BlocksRepository>(
  (ref) => SupabaseBlocksRepository(Supabase.instance.client),
);

final reportsRepositoryProvider = Provider<ReportsRepository>(
  (ref) => SupabaseReportsRepository(Supabase.instance.client),
);

/// Whether the signed-in person ([blockerId]) has blocked [personId].
final isBlockedProvider = FutureProvider.autoDispose
    .family<bool, ({String blockerId, String personId})>(
      (ref, pair) => ref
          .watch(blocksRepositoryProvider)
          .isBlocked(blockerId: pair.blockerId, personId: pair.personId),
      retry: noAutomaticRetry,
    );
