/// Why a wishlist call didn't go through (bday-2). The server's codes are
/// named in `20261218190000_birthday_wishlist.sql`'s header and mapped in
/// [wishlistProblemForCode].
enum WishlistProblem {
  /// No such plan, or the caller can't see it: not in its group, their own
  /// birthday, not open yet or closed.
  planNotFound,

  /// The wish isn't there any more: its owner removed it, or it was never
  /// on this plan's birthday person's list.
  wishNotFound,

  /// Someone else claimed it first.
  taken,

  /// The link or its name isn't one the server takes, or the list already
  /// has `wish_links_max_count` links.
  refused,

  /// Anything else, no connection included.
  unreachable,
}

/// A wishlist call that didn't go through, and why.
class WishlistFailure implements Exception {
  const WishlistFailure(this.problem);

  final WishlistProblem problem;

  @override
  String toString() => 'WishlistFailure(${problem.name})';
}

/// The problem a server error [code] stands for: RD086
/// birthday_plan_not_found (bday-1's), RD088 wish_not_found, RD089
/// wish_taken, and 23514 for a link, a name or a count the server refuses.
/// PGRST116 is a change or a read of one wish that found no row.
WishlistProblem wishlistProblemForCode(String? code) => switch (code) {
  'RD086' || 'RD001' || '42501' => WishlistProblem.planNotFound,
  'RD088' || 'PGRST116' => WishlistProblem.wishNotFound,
  'RD089' => WishlistProblem.taken,
  '23514' || '22001' => WishlistProblem.refused,
  _ => WishlistProblem.unreachable,
};
