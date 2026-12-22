import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/wishlist_repository.dart';
import '../data/wishlist_repository_provider.dart';
import 'wishlist_providers.dart';
import 'wishlist_send.dart';

/// Your wishlist as your profile shows it while it differs from the last
/// read: links just added, changed or removed. Null while it shows
/// [myWishlistProvider]'s list as it is; every read of that list puts it
/// back to null.
final myWishlistControllerProvider =
    NotifierProvider.autoDispose<MyWishlistController, List<Wish>?>(
      MyWishlistController.new,
    );

/// Your wishlist as your profile shows it: [myWishlistProvider]'s, with
/// [myWishlistControllerProvider]'s changes in place.
final shownMyWishlistProvider = Provider.autoDispose<AsyncValue<List<Wish>>>((
  ref,
) {
  final read = ref.watch(myWishlistProvider);
  final shown = ref.watch(myWishlistControllerProvider);
  return shown == null ? read : AsyncData(shown);
});

/// Adds, changes and removes links on your own wishlist (Builds 1).
///
/// A removal shows at once and saves behind, and comes back if it fails;
/// a new or changed link shows once it saved. Each returns null when it
/// saved, or the problem to word. A link that is gone already, removed
/// from another phone, reads the list again.
class MyWishlistController extends Notifier<List<Wish>?> {
  @override
  List<Wish>? build() {
    ref.watch(myWishlistProvider);
    return null;
  }

  List<Wish>? get _shown => state ?? ref.read(myWishlistProvider).value;

  WishlistRepository get _wishes => ref.read(wishlistRepositoryProvider);

  /// Adds a link to the end of the list once it saved.
  Future<WishlistProblem?> add({required String url, String? name}) async {
    Wish? saved;
    final problem = await sendWishChange(() async {
      saved = await _wishes.add(url: url, name: name);
    });
    final wish = saved;
    // Its screen may have gone meanwhile, and this with it.
    if (!ref.mounted) return problem;
    if (wish != null) state = [...?_shown, wish];
    return problem;
  }

  /// Changes [wishId]'s link and name once it saved.
  Future<WishlistProblem?> change(
    String wishId, {
    required String url,
    String? name,
  }) async {
    Wish? saved;
    final problem = await sendWishChange(() async {
      saved = await _wishes.change(wishId, url: url, name: name);
    });
    final wish = saved;
    if (!ref.mounted) return problem;
    final list = _shown;
    if (wish != null && list != null) {
      state = [for (final it in list) it.id == wishId ? wish : it];
    }
    if (problem == WishlistProblem.wishNotFound) _readAgain();
    return problem;
  }

  /// Takes [wishId] off the list at once, and puts it back where it was if
  /// the server didn't take it off.
  Future<WishlistProblem?> remove(String wishId) async {
    final list = _shown;
    final at = list?.indexWhere((wish) => wish.id == wishId) ?? -1;
    if (list == null || at < 0) return null;
    final removed = list[at];
    state = [...list]..removeAt(at);
    final problem = await sendWishChange(() => _wishes.remove(wishId));
    if (problem == null || !ref.mounted) return problem;
    final now = [...?_shown];
    if (!now.any((wish) => wish.id == wishId)) {
      now.insert(at.clamp(0, now.length), removed);
    }
    state = now;
    return problem;
  }

  void _readAgain() => ref.invalidate(myWishlistProvider);
}
