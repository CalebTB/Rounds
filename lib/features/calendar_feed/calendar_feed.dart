import 'package:flutter/foundation.dart';

/// Your calendar feed: the secret in your private link, and whether
/// friends' birthdays are in it. Events always are.
@immutable
class CalendarFeed {
  const CalendarFeed({required this.token, required this.birthdays});

  /// The url-safe secret in the link (A–Z, a–z, 0–9, `_` and `-`).
  final String token;

  /// Whether friends' birthdays are in the feed, one all-day entry each.
  final bool birthdays;

  CalendarFeed copyWith({String? token, bool? birthdays}) => CalendarFeed(
    token: token ?? this.token,
    birthdays: birthdays ?? this.birthdays,
  );

  @override
  bool operator ==(Object other) =>
      other is CalendarFeed &&
      other.token == token &&
      other.birthdays == birthdays;

  @override
  int get hashCode => Object.hash(token, birthdays);
}
