import 'package:flutter/foundation.dart';

/// Secret Santa's limits, from `app_config` (Sprint 3 note, decision 6):
/// the fewest people a draw takes (`secret_santa_min_people`), the largest
/// gift limit (`secret_santa_budget_max_cents`), and the wish list's
/// longest note, most links, longest link name and longest link
/// (`wish_note_max_length`, `wish_links_max_count`,
/// `wish_link_name_max_length`, `wish_link_url_max_length`).
///
/// Lengths are counted as the server counts them: in code points, as
/// [EventLimits] are. The app writes no number of its own.
@immutable
class SantaLimits {
  const SantaLimits({
    required this.minPeople,
    required this.budgetMaxCents,
    required this.note,
    required this.links,
    required this.linkName,
    required this.linkUrl,
  });

  final int minPeople;
  final int budgetMaxCents;
  final int note;
  final int links;
  final int linkName;
  final int linkUrl;

  /// The largest gift limit, in whole dollars.
  int get budgetMaxDollars => budgetMaxCents ~/ 100;

  @override
  bool operator ==(Object other) =>
      other is SantaLimits &&
      other.minPeople == minPeople &&
      other.budgetMaxCents == budgetMaxCents &&
      other.note == note &&
      other.links == links &&
      other.linkName == linkName &&
      other.linkUrl == linkUrl;

  @override
  int get hashCode =>
      Object.hash(minPeople, budgetMaxCents, note, links, linkName, linkUrl);

  @override
  String toString() =>
      'SantaLimits($minPeople people, $budgetMaxCents cents, '
      '$note, $links links, $linkName, $linkUrl)';
}
