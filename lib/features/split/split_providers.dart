import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/auth/auth_providers.dart';
import 'split_offer.dart';
import 'split_repository.dart';
import 'supabase_split_repository.dart';

/// Where the host's split offers come from.
final splitRepositoryProvider = Provider<SplitRepository>(
  (ref) => SupabaseSplitRepository(Supabase.instance.client),
);

/// The signed-in person's open split offers, the latest ended first, read
/// again for whoever signs in next.
final splitOffersProvider = FutureProvider.autoDispose<List<SplitOffer>>((ref) {
  ref.watch(currentPersonProvider.select((person) => person?.id));
  return ref.watch(splitRepositoryProvider).offers();
});
