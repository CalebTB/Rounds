import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/state/no_retry.dart';
import '../data/bring_failure.dart';
import '../data/bring_repository.dart';
import '../data/supabase_bring_repository.dart';
import '../models/bring_list.dart';

/// What the Bring list screen and its card read and save through.
final bringRepositoryProvider = Provider<BringRepository>(
  (ref) => SupabaseBringRepository(Supabase.instance.client),
);

/// One event's bring list as the server holds it, by the event's id. Fails
/// with `BringFailure(BringProblem.notFound)` when the person can't see the
/// event or nobody is signed in.
///
/// A pull down refreshes it with `BringController.refresh`, which throws
/// when the refresh fails. While it refreshes, and after a failed refresh,
/// `.value` is still what was on screen.
///
/// The screen and the card show [shownBringListProvider]
/// (`bring_controller.dart`), which puts the changes still saving in place.
final bringListProvider = FutureProvider.autoDispose.family<BringList, String>((
  ref,
  eventId,
) {
  final personId = ref.watch(
    currentPersonProvider.select((person) => person?.id),
  );
  if (personId == null) throw const BringFailure(BringProblem.notFound);
  return ref.watch(bringRepositoryProvider).load(eventId, personId: personId);
}, retry: noAutomaticRetry);
