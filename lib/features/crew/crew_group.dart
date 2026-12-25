import 'package:flutter/foundation.dart';

/// A member's part in the group.
enum CrewRole { owner, member }

/// One active member of the group, as everyone in it can see them: first
/// name and birthday month and day. Never the birth year.
@immutable
class CrewMember {
  const CrewMember({
    required this.id,
    required this.firstName,
    required this.birthMonth,
    required this.birthDay,
    required this.role,
    required this.joinedAt,
    required this.joinOrder,
  });

  /// Someone known only from an event they are on (Sprint 17): the host of
  /// a one-off, or a guest with an account. Their birthday is never read,
  /// so its month and day are 0, and
  /// when they joined is unknown.
  CrewMember.onEvent({
    required this.id,
    required this.firstName,
    required this.joinOrder,
    this.role = CrewRole.member,
  }) : birthMonth = 0,
       birthDay = 0,
       joinedAt = DateTime.utc(0);

  /// Their account id, the same as `SignedInPerson.id`.
  final String id;
  final String firstName;

  /// 1 to 12; 0 with [birthDay] when there is no birthday to show: for
  /// someone known only from an event, or whose profile has none yet, made
  /// on the website (Sprint 18).
  final int birthMonth;
  final int birthDay;

  final CrewRole role;
  final DateTime joinedAt;

  /// Their place in the order the active members joined, from 0. Their
  /// avatar colour no longer comes from it: `AvatarColor.forPerson` gives
  /// one colour for every group (Sprint 16).
  final int joinOrder;

  bool get isOwner => role == CrewRole.owner;

  /// Whether they have a birthday to show. Without one they are left out
  /// of every birthday list and tile (`upcomingBirthdays`), and their row
  /// has no birthday line.
  bool get hasBirthday => birthMonth != 0 && birthDay != 0;

  @override
  bool operator ==(Object other) =>
      other is CrewMember &&
      other.id == id &&
      other.firstName == firstName &&
      other.birthMonth == birthMonth &&
      other.birthDay == birthDay &&
      other.role == role &&
      other.joinedAt == joinedAt &&
      other.joinOrder == joinOrder;

  @override
  int get hashCode => Object.hash(
    id,
    firstName,
    birthMonth,
    birthDay,
    role,
    joinedAt,
    joinOrder,
  );

  @override
  String toString() => 'CrewMember($firstName, ${role.name}, #$joinOrder)';
}

/// The signed-in person's group, with its active members.
@immutable
class CrewGroup {
  const CrewGroup({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.members,
    this.photoPath,
  });

  final String id;
  final String name;
  final String ownerId;

  /// The group photo's path in the private `group-photos` bucket
  /// (`<group id>/<file>`), or null while the letter tile stands in. A
  /// screen draws it through `GroupMark`, which signs the path.
  final String? photoPath;

  /// Everyone in the group now, in the order they joined: the owner first.
  /// A screen puts "you" first itself.
  final List<CrewMember> members;

  /// [personId]'s membership, or null when they aren't in the group.
  CrewMember? member(String personId) {
    for (final member in members) {
      if (member.id == personId) return member;
    }
    return null;
  }

  /// The group's owner.
  CrewMember? get owner => member(ownerId);

  /// Everyone but [personId], in the order they joined.
  List<CrewMember> others(String personId) => [
    for (final member in members)
      if (member.id != personId) member,
  ];

  @override
  bool operator ==(Object other) =>
      other is CrewGroup &&
      other.id == id &&
      other.name == name &&
      other.ownerId == ownerId &&
      other.photoPath == photoPath &&
      listEquals(other.members, members);

  @override
  int get hashCode =>
      Object.hash(id, name, ownerId, photoPath, Object.hashAll(members));

  @override
  String toString() => 'CrewGroup($name, ${members.length} members)';
}
