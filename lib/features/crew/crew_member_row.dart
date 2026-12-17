import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'crew_group.dart';

/// One member on the Crew tab (MvpCrew): their initial on their colour,
/// their first name ("You" on your own row), "Birthday Mar 9", and the
/// Owner chip on the owner.
///
/// With [onOpen] the row opens a profile, a friend's or, on your own row,
/// Your profile (Sprint 11), and ends in the chevron.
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
    // No birthday line for someone with none yet (Sprint 18).
    final birthday = member.hasBirthday
        ? strings.crewBirthday(
            DateTime(_anyLeapYear, member.birthMonth, member.birthDay),
          )
        : null;
    return AppListRow(
      title: isYou ? strings.crewYou : member.firstName,
      subtitle: birthday,
      leading: AppAvatar(
        name: member.firstName,
        color: AvatarColor.forPerson(member.id),
        personId: member.id,
      ),
      trailing: member.isOwner
          ? AppChip(label: strings.crewOwner, compact: true)
          : null,
      onTap: onOpen,
    );
  }
}
