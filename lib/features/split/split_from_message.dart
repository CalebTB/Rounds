import 'package:flutter/foundation.dart';

import 'came_person.dart';

/// What Split it opens Split the cost with (V2ExpenseFromChat; Chat piece
/// 4, Builds 4): the message for the banner, and the people to split
/// among, you first as the one who paid. Before the event's day ends they
/// are everyone Going ([going]); after it, who came. The total and what it
/// was for go in the route's query, as for any Split the cost.
@immutable
class SplitFromMessage {
  const SplitFromMessage({
    required this.text,
    required this.people,
    required this.going,
  });

  /// Your own message's words, for the banner: Split it is only offered
  /// on your own message.
  final String text;

  /// Who it is split among, you first.
  final List<CamePerson> people;

  /// Whether the event's day hasn't ended: the list reads "Going · 8", not
  /// "Who came · 8".
  final bool going;

  @override
  bool operator ==(Object other) =>
      other is SplitFromMessage &&
      other.text == text &&
      listEquals(other.people, people) &&
      other.going == going;

  @override
  int get hashCode => Object.hash(text, Object.hashAll(people), going);
}
