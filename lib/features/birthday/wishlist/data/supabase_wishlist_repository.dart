import 'package:supabase_flutter/supabase_flutter.dart';

import 'wishlist_repository.dart';

/// Everyone's wishlist and the claims on it (bday-2), through
/// `20261218190000_birthday_wishlist.sql`:
///
/// - `wishlist_items`, read and written straight by its owner (row-level
///   security keeps it to their own rows; the server sets the owner and
///   the order, and refuses an eleventh link).
/// - `plan_wishlist`: a plan's wishes, each open, taken or yours.
/// - `claim_wish` and `unclaim_wish`.
///
/// Every request's error is read by its code alone
/// ([wishlistProblemForCode]).
class SupabaseWishlistRepository implements WishlistRepository {
  SupabaseWishlistRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'wishlist_items';
  static const _columns = 'id, name, url';

  @override
  Future<List<Wish>> mine() => _call(() async {
    final me = _client.auth.currentUser?.id;
    if (me == null) throw const WishlistFailure(WishlistProblem.unreachable);
    final rows = await _client
        .from(_table)
        .select(_columns)
        .eq('user_id', me)
        .order('position');
    return [for (final row in rows) _wishFrom(row)];
  });

  @override
  Future<Wish> add({required String url, String? name}) => _call(
    () async => _wishFrom(
      await _client
          .from(_table)
          .insert({'url': url, 'name': name})
          .select(_columns)
          .single(),
    ),
  );

  @override
  Future<Wish> change(String wishId, {required String url, String? name}) =>
      _call(
        () async => _wishFrom(
          await _client
              .from(_table)
              .update({'url': url, 'name': name})
              .eq('id', wishId)
              .select(_columns)
              .single(),
        ),
      );

  @override
  Future<void> remove(String wishId) =>
      _call(() => _client.from(_table).delete().eq('id', wishId));

  @override
  Future<List<PlanWish>> forPlan(String planId) => _call(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'plan_wishlist',
      params: {'target_plan_id': planId},
    );
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        PlanWish(wish: _wishFrom(row), state: _stateFrom(row['state'])),
    ];
  });

  @override
  Future<void> claim(String planId, String wishId) => _call(
    () => _client.rpc<void>(
      'claim_wish',
      params: {'target_plan_id': planId, 'target_item_id': wishId},
    ),
  );

  @override
  Future<void> unclaim(String planId, String wishId) => _call(
    () => _client.rpc<void>(
      'unclaim_wish',
      params: {'target_plan_id': planId, 'target_item_id': wishId},
    ),
  );

  static Wish _wishFrom(Map<String, dynamic> row) => Wish(
    id: row['id'] as String,
    url: row['url'] as String,
    name: row['name'] as String?,
  );

  static WishState _stateFrom(Object? state) => switch (state) {
    'open' => WishState.open,
    'taken' => WishState.taken,
    'yours' => WishState.yours,
    _ => throw const WishlistFailure(WishlistProblem.unreachable),
  };

  /// Runs a request, and turns its error into a [WishlistFailure] by the
  /// error's code alone. No answer at all, or one that can't be read, is
  /// the server not reached.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on WishlistFailure {
      rethrow;
    } on PostgrestException catch (error) {
      throw WishlistFailure(wishlistProblemForCode(error.code));
    } on Exception {
      throw const WishlistFailure(WishlistProblem.unreachable);
    } on TypeError {
      throw const WishlistFailure(WishlistProblem.unreachable);
    }
  }
}
