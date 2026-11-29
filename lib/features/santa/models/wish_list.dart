import 'package:flutter/foundation.dart';

import '../../../core/widgets/tile/link_site.dart';

/// One link tile on a wish list: an http or https link, and an optional
/// name for it. Nothing is fetched from the site.
@immutable
class WishLink {
  const WishLink({required this.url, this.name});

  /// The link, as `isWishLink` takes it.
  final String url;

  /// What the friend called it, or null: the tile then shows the site.
  final String? name;

  Uri get uri => Uri.parse(url);

  /// The site the link is on, as its tile shows it: the host without a
  /// leading "www.", such as "example.com".
  String get site => siteOf(uri);

  @override
  bool operator ==(Object other) =>
      other is WishLink && other.url == url && other.name == name;

  @override
  int get hashCode => Object.hash(url, name);

  @override
  String toString() => 'WishLink($url, $name)';
}

/// One person's wish list for one Secret Santa: a note and link tiles
/// (`ss_wishes`). Optional: someone who never wrote one has an empty one.
@immutable
class WishList {
  const WishList({this.note, this.links = const []});

  static const empty = WishList();

  /// The note, trimmed, or null for none.
  final String? note;

  /// The link tiles, in the order they were added.
  final List<WishLink> links;

  bool get isEmpty => (note == null || note!.isEmpty) && links.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is WishList && other.note == note && listEquals(other.links, links);

  @override
  int get hashCode => Object.hash(note, Object.hashAll(links));

  @override
  String toString() =>
      'WishList(${note?.length ?? 0} chars, '
      '${links.length} links)';
}
