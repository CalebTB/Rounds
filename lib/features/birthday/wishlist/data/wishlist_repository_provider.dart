import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_wishlist_repository.dart';
import 'wishlist_repository.dart';

/// Where wishlists and claims come from: the server (Part A). Tests
/// override it with `FakeWishlistRepository`.
final wishlistRepositoryProvider = Provider<WishlistRepository>(
  (ref) => SupabaseWishlistRepository(Supabase.instance.client),
);
