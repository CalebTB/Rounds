import 'package:flutter/foundation.dart';

import '../../core/widgets/avatar/avatar_color.dart';
import '../crew/crew_group.dart';
import '../money/expense.dart';

/// Someone a cost can be split with, as a tile under "Split evenly
/// between" (MvpExpenseNew): their id, their first name and their avatar
/// colour.
@immutable
class SplitPerson {
  const SplitPerson({
    required this.id,
    required this.name,
    required this.color,
  });

  /// [member] of the group, in their join-order colour.
  factory SplitPerson.ofMember(CrewMember member) => SplitPerson(
    id: member.id,
    name: member.firstName,
    color: AvatarColor.forJoinOrder(member.joinOrder),
  );

  final String id;
  final String name;
  final AvatarColor color;

  /// Every active member of [crew], in the order they joined (Caleb, Dec
  /// 1), then, for a cost being changed ([shares]), anyone in it who has
  /// since left, by the name the cost kept, so they can still be left out.
  static List<SplitPerson> everyone(
    CrewGroup crew, {
    List<ExpenseShare> shares = const [],
  }) => [
    for (final member in crew.members) SplitPerson.ofMember(member),
    for (final share in shares)
      if (crew.member(share.personId) == null)
        SplitPerson(
          id: share.personId,
          name: share.name ?? '',
          color: AvatarColor.forJoinOrder(crew.members.length),
        ),
  ];

  @override
  bool operator ==(Object other) =>
      other is SplitPerson &&
      other.id == id &&
      other.name == name &&
      other.color == color;

  @override
  int get hashCode => Object.hash(id, name, color);
}
