import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../crew/crew_group.dart';

/// A person's face on a money row (MvpMoney, MvpExpense): their initial on
/// their colour, by the order they joined the group (Avatar README), as
/// the Crew tab draws them. Someone who has left keeps the initial of the
/// name the cost kept, on `lavender`, as Secret Santa and chat show a
/// person who left.
class MoneyFace extends StatelessWidget {
  const MoneyFace({
    super.key,
    required this.personId,
    required this.name,
    required this.crew,
  });

  final String personId;

  /// Their first name, as the money read kept it.
  final String name;

  /// The group, for their colour.
  final CrewGroup crew;

  @override
  Widget build(BuildContext context) {
    final member = crew.member(personId);
    return AppAvatar(
      name: member?.firstName ?? name,
      color: member == null
          ? AvatarColor.lavender
          : AvatarColor.forJoinOrder(member.joinOrder),
      personId: personId,
    );
  }
}
