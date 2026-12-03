import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'crew_group.dart';

/// One member on the Crew tab (MvpCrew): their initial on their colour,
/// their first name ("You" on your own row), "Birthday Mar 9", and the
/// Owner chip on the owner.
///
/// With [onOpen], a friend's row opens their profile and ends in the
/// chevron. Your own row has none: MvpCrew links it to Your profile, which
/// is Sprint 11's.
class CrewMemberRow extends StatelessWidget {
  const CrewMemberRow({
    super.key,
    required this.member,
    required this.isYou,
    this.onOpen,
  });

  final CrewMember member;
  final bool isYou;
  final VoidCallback? onOpen;

  /// Any leap year, so a Feb 29 birthday stays Feb 29. The year is never
  /// shown.
  static const _anyLeapYear = 2000;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final birthday = DateTime(_anyLeapYear, member.birthMonth, member.birthDay);
    return AppListRow(
      title: isYou ? strings.crewYou : member.firstName,
      subtitle: strings.crewBirthday(birthday),
      leading: AppAvatar(
        name: member.firstName,
        color: AvatarColor.forJoinOrder(member.joinOrder),
        personId: member.id,
      ),
      trailing: member.isOwner
          ? AppChip(label: strings.crewOwner, compact: true)
          : null,
      onTap: onOpen,
    );
  }
}
