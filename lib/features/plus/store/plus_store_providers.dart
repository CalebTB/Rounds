import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/plus_buy_open.dart';
import '../../../core/links/link_providers.dart';
import '../pass/pass_providers.dart';
import 'no_plus_store.dart';
import 'plus_store.dart';
import 'stand_in_plus_store.dart';
import 'stand_in_when_none_store.dart';
import 'store_kit_plus_store.dart';
import 'supabase_apple_notices.dart';

/// The phone's own store: Apple's on an iPhone, none on Android. It hears
/// Apple from the moment it is first read. Screens read
/// [plusStoreProvider].
final phonePlusStoreProvider = Provider<PlusStore>((ref) {
  if (defaultTargetPlatform != TargetPlatform.iOS) return const NoPlusStore();
  final store = StoreKitPlusStore(
    notices: SupabaseAppleNotices(Supabase.instance.client.functions),
    links: ref.watch(linkOpenerProvider),
  )..start();
  ref.onDispose(store.dispose);
  return store;
});

/// Where this phone buys Rounds+: Apple's store on an iPhone, nowhere on
/// Android. A debug build on an iPhone has the stand-in behind Apple's, for
/// when Apple has neither product.
///
/// `kReleaseMode` is a constant, so a release build keeps none of what
/// follows the first line: no stand-in.
final plusStoreProvider = Provider<PlusStore>((ref) {
  if (kReleaseMode) return ref.watch(phonePlusStoreProvider);
  final phone = ref.watch(phonePlusStoreProvider);
  if (!kDebugMode || !phone.canBuy) return phone;
  final standIn = StandInPlusStore(
    ref.watch(passRepositoryProvider),
    openGroupId: () => ref.read(plusBuyOpenProvider)?.groupId,
  );
  final store = StandInWhenNoneStore(apple: phone, standIn: standIn);
  ref.onDispose(store.dispose);
  ref.onDispose(standIn.dispose);
  return store;
});

/// Hears the store from the moment Rounds opens, with nobody on the Buy
/// screen: a renewal, an approved Ask to Buy, a purchase the server didn't
/// get last time. The app reads it once; hearing Apple starts with the
/// store.
final plusStoreWatchProvider = Provider<void>((ref) {
  ref.watch(plusStoreProvider);
});
