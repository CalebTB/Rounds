import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/state/no_retry.dart';
import '../data/santa_failure.dart';
import '../data/santa_repository.dart';
import '../data/supabase_santa_repository.dart';
import '../models/santa_detail.dart';

/// What the Secret Santa screen and its card read and save through.
final santaRepositoryProvider = Provider<SantaRepository>(
  (ref) => SupabaseSantaRepository(Supabase.instance.client),
);

/// One event's Secret Santa as the signed-in person can read it, by the
/// event's id. Fails with `SantaFailure(SantaProblem.off)` when the event
/// has Secret Santa off, and notFound when the person can't see the event
/// or nobody is signed in.
///
/// A pull down refreshes it with `SantaController.refresh` (or
/// `ref.refresh(santaDetailProvider(id).future)`), which throws when the
/// refresh fails. While it refreshes, and after a failed refresh, `.value`
/// is still what was on screen: show it, and only show the error state
/// when there is no value at all.
///
/// The screen shows [shownSantaProvider], which puts an answer still
/// saving in place.
final santaDetailProvider = FutureProvider.autoDispose
    .family<SantaDetail, String>((ref, eventId) {
      final personId = ref.watch(
        currentPersonProvider.select((person) => person?.id),
      );
      if (personId == null) throw const SantaFailure(SantaProblem.notFound);
      return ref
          .watch(santaRepositoryProvider)
          .load(eventId, personId: personId);
    }, retry: noAutomaticRetry);
