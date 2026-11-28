import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The group card's Invite on the Crew tab (MvpCrew, MvpCrewSolo): small,
/// coral, with the plus. It opens Invite to group. The skeleton holds its
/// place with this same button, so the two are always one size.
class CrewInviteButton extends StatelessWidget {
  const CrewInviteButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: AppLocalizations.of(context).crewInvite,
      icon: AppIcons.plus,
      size: AppButtonSize.small,
      tone: AppButtonTone.accent,
      onPressed: onPressed,
    );
  }
}
