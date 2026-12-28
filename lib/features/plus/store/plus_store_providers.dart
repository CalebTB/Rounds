import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/plus_buy_open.dart';
import '../pass/pass_providers.dart';
import 'no_plus_store.dart';
import 'plus_store.dart';
import 'stand_in_plus_store.dart';

/// Where this phone buys Rounds+. In a debug build on an iPhone it is the
/// stand-in; everywhere else nothing is sold yet (plus-1 Part S brings
/// Apple's store).
///
/// `kReleaseMode` is a constant, so a release build keeps none of what
/// follows the first line: no stand-in.
final plusStoreProvider = Provider<PlusStore>((ref) {
  if (kReleaseMode) return const NoPlusStore();
  final standsIn = kDebugMode && defaultTargetPlatform == TargetPlatform.iOS;
  if (!standsIn) return const NoPlusStore();
  final store = StandInPlusStore(
    ref.watch(passRepositoryProvider),
    openGroupId: () => ref.read(plusBuyOpenProvider)?.groupId,
  );
  ref.onDispose(store.dispose);
  return store;
});

/// Hears the store from the moment Rounds opens, with nobody on the Buy
/// screen: a renewal, an approved Ask to Buy. The app reads it once. Empty
/// until Apple's store is in (plus-1 Part S).
final plusStoreWatchProvider = Provider<void>((ref) {});
