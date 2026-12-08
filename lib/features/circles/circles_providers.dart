import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/state/no_retry.dart';
import 'circle.dart';
import 'circles_repository.dart';
import 'supabase_circles_repository.dart';

/// What the circle screens, Who's it for and the cost form read circles
/// through.
final circlesRepositoryProvider = Provider<CirclesRepository>(
  (ref) => SupabaseCirclesRepository(Supabase.instance.client),
);

/// The caller's circles in a group, by the group's id, oldest first.
///
/// A pull down refreshes it with
/// `ref.refresh(groupCirclesProvider(id).future)`. After a change, the
/// screen that made it invalidates this.
final groupCirclesProvider = FutureProvider.autoDispose
    .family<List<Circle>, String>(
      (ref, groupId) =>
          ref.watch(circlesRepositoryProvider).groupCircles(groupId),
      retry: noAutomaticRetry,
    );
