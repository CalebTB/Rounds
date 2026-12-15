import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/state/no_retry.dart';
import 'headcount.dart';
import 'headcount_controller.dart';
import 'headcount_repository.dart';
import 'supabase_headcount_repository.dart';

/// The crew chat's headcounts on the server.
final headcountRepositoryProvider = Provider<HeadcountRepository>(
  (ref) => SupabaseHeadcountRepository(Supabase.instance.client),
);

/// A headcount by its group and its id: the group's, so one channel
/// hears every headcount in its crew chat.
typedef HeadcountKey = ({String groupId, String headcountId});

/// Counts each time a headcount in the group, or an answer to one, may
/// have changed (Realtime). Heard while a card shows; the channel closes
/// once none does.
final headcountChangesProvider = StreamProvider.autoDispose.family<int, String>(
  (ref, groupId) {
    var heard = 0;
    return ref
        .watch(headcountRepositoryProvider)
        .changes(groupId)
        .map((_) => ++heard);
  },
);

/// One headcount with its answers, kept live while its card shows
/// (`HeadcountController`). A failed first read isn't tried again by
/// itself: the card offers Try again.
final headcountProvider = AsyncNotifierProvider.autoDispose
    .family<HeadcountController, Headcount, HeadcountKey>(
      HeadcountController.new,
      retry: noAutomaticRetry,
    );
