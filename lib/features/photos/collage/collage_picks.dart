import 'package:flutter/foundation.dart';

import '../../../core/theme/collage_amounts.dart';

/// The photos picked for a collage, by their ids, in the order they were
/// picked, which is the order they are placed (Motion 58, "The first is
/// the big one"). Never more than `CollageAmounts.most`.
@immutable
class CollagePicks {
  const CollagePicks([this.ids = const []]);

  final List<String> ids;

  int get count => ids.length;
  bool get isEmpty => ids.isEmpty;

  /// Whether six are picked, so another waits until one is taken out.
  bool get isFull => ids.length >= CollageAmounts.most;

  /// The number on the photo [id], from 1, or null when it isn't picked.
  int? numberOf(String id) {
    final at = ids.indexOf(id);
    return at < 0 ? null : at + 1;
  }

  /// After a tap on the photo [id]: a picked one comes out and the numbers
  /// after it close up; another goes in at the end while there is room.
  CollagePicks tapped(String id) {
    if (ids.contains(id)) {
      return CollagePicks([
        for (final other in ids)
          if (other != id) other,
      ]);
    }
    return isFull ? this : CollagePicks([...ids, id]);
  }

  /// Without the photos that aren't on the event any more. The same picks
  /// when all of them still are.
  CollagePicks among(Set<String> here) {
    if (ids.every(here.contains)) return this;
    return CollagePicks([
      for (final id in ids)
        if (here.contains(id)) id,
    ]);
  }

  @override
  bool operator ==(Object other) =>
      other is CollagePicks && listEquals(other.ids, ids);

  @override
  int get hashCode => Object.hashAll(ids);
}
