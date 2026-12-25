import 'package:flutter/foundation.dart';

import '../../events/rsvp_response.dart';
import '../event_person.dart';

/// How someone comes into a group made from a one-off (V2RoundGroup).
enum RoundJoin {
  /// Its host, who makes it: "Owner".
  owner,

  /// Someone with an account, added as a member: "Has Rounds".
  hasRounds,

  /// A guest from the web, who is sent the group's invite link: "Gets the
  /// link".
  getsLink,
}

/// One of those who came, on New group's "Who's in".
@immutable
class RoundPerson {
  const RoundPerson({
    required this.key,
    required this.name,
    required this.join,
    required this.isYou,
  });

  /// Who they are across reads (`EventPerson.key`).
  final String key;
  final String name;
  final RoundJoin join;
  final bool isYou;

  @override
  bool operator ==(Object other) =>
      other is RoundPerson &&
      other.key == key &&
      other.name == name &&
      other.join == join &&
      other.isYou == isYou;

  @override
  int get hashCode => Object.hash(key, name, join, isYou);
}

/// Who came to a finished one-off, from [people] (`event_people`), as
/// [personId] sees them (Sprint 17, V2RoundGroup): its host first, as
/// Owner, then everyone else who was going, those with accounts before
/// the web guests. Nobody else is in the group.
List<RoundPerson> roundPeople(List<EventPerson> people, String personId) {
  RoundPerson of(EventPerson person) => RoundPerson(
    key: person.key,
    name: person.displayName,
    join: person.isHost
        ? RoundJoin.owner
        : person.hasAccount
        ? RoundJoin.hasRounds
        : RoundJoin.getsLink,
    isYou: person.userId == personId,
  );
  final came = [
    for (final person in people)
      if (person.isHost || person.answer == RsvpResponse.going) of(person),
  ];
  return [
    ...came.where((one) => one.join == RoundJoin.owner),
    ...came.where((one) => one.join == RoundJoin.hasRounds),
    ...came.where((one) => one.join == RoundJoin.getsLink),
  ];
}
