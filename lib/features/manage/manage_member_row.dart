import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';

/// One member in the owner's Members list (MvpManage): their initial on
/// their colour, their first name ("You" on your own row), "Birthday Mar
/// 9", and at the end the owner's Owner tag or, on everyone else, a small
/// `fill` Remove, heard as "Remove Tess".
///
/// The row itself goes nowhere: it has a button (ListRow README). While
/// their removal is on its way, Remove reads "Removing" with the loader.
class ManageMemberRow extends StatelessWidget {
  const ManageMemberRow({
    super.key,
    required this.member,
    required this.isYou,
    this.removing = false,
    required this.onRemove,
  });

  final CrewMember member;
  final bool isYou;

  /// Whether their removal is on its way.
  final bool removing;

  /// Removes them, after asking. Unused on the owner's row.
  final VoidCallback onRemove;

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
          : Semantics(
              button: true,
              label: strings.manageRemoveLabel(member.firstName),
              onTap: onRemove,
              excludeSemantics: true,
              child: AppButton(
                label: strings.manageRemove,
                size: AppButtonSize.small,
                tone: AppButtonTone.secondary,
                onPressed: onRemove,
                loading: removing,
                loadingLabel: strings.manageRemoving,
              ),
            ),
    );
  }
}
