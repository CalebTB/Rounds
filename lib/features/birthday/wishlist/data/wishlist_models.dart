import 'package:flutter/foundation.dart';

import '../../../../core/widgets/tile/link_site.dart';

/// One wish on a person's wishlist (`wishlist_items`, bday-2): an http or
/// https link and an optional name for it, as Secret Santa's wish links
/// are (Decided 2, 3). Nothing is fetched from the site.
@immutable
class Wish {
  const Wish({required this.id, required this.url, this.name});

  final String id;

  /// The link, as the server keeps it.
  final String url;

  /// What its owner called it, or null: the tile then shows the site.
  final String? name;

  Uri get uri => Uri.parse(url);

  /// The site the link is on, as its tile shows it ("example.com").
  String get site => siteOf(uri);

  @override
  bool operator ==(Object other) =>
      other is Wish && other.id == id && other.url == url && other.name == name;

  @override
  int get hashCode => Object.hash(id, url, name);

  @override
  String toString() => 'Wish($id, $url, $name)';
}

/// Where a wish stands for the friend reading a birthday plan's wishlist
/// (Builds 3, 5).
enum WishState {
  /// Nobody has claimed it in this plan.
  open,

  /// Someone else has, and the reader never learns who.
  taken,

  /// The reader has: "You're getting this", with Undo.
  yours,

  /// Its link is the plan's gift chip-in's link (bday-3, Builds 8): "The
  /// group's chip-in", which opens the chip-in, to every friend in the
  /// plan, whoever had claimed it. It can't be claimed.
  chipIn,
}

/// One wish as a friend sees it on a birthday plan (`plan_wishlist`): the
/// wish and its state for them, in its owner's order.
@immutable
class PlanWish {
  const PlanWish({required this.wish, required this.state});

  final Wish wish;
  final WishState state;

  @override
  bool operator ==(Object other) =>
      other is PlanWish && other.wish == wish && other.state == state;

  @override
  int get hashCode => Object.hash(wish, state);

  @override
  String toString() => 'PlanWish(${wish.id}, ${state.name})';
}
