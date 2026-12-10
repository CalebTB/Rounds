import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'manage_row_icon.dart';
import 'manage_working.dart';

/// A member's Leave group row (MvpManageMember): the leave icon on its
/// `bg` tile and "Leave group" in `body`, both in `danger`, no chevron, at
/// least `row-min` tall, the whole row the target. It asks first.
///
/// The board leads it with its icon, where the ListRow README's
/// destructive row has none, so it is laid out here as an `AppListRow`
/// lays out a row with an icon tile. While the leave is on its way, the
/// loader sits at its end and a tap does nothing (Caleb, Dec 1).
///
/// The owner's Delete group is the same row with the trash icon (Caleb,
/// Dec 10): no board draws it, so it takes Leave group's look.
class ManageLeaveRow extends StatelessWidget {
  const ManageLeaveRow({
    super.key,
    required this.onTap,
    this.leaving = false,
    this.label,
    this.icon = AppIcons.leave,
  });

  final VoidCallback onTap;

  /// Its words in place of "Leave group": a one-off's "Leave this one-off"
  /// (V2OneOffSettings, Sprint 17).
  final String? label;

  /// Its icon: the leave icon, or the trash icon for Delete group.
  final AppIcons icon;

  /// Whether the leave is on its way.
  final bool leaving;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: leaving ? null : onTap,
      child: RowHairline(
        hasLeading: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space4,
              vertical: AppSpacing.space2,
            ),
            child: Row(
              spacing: AppSpacing.space3,
              children: [
                ManageRowIcon(icon, ink: c.danger),
                Expanded(
                  child: Text(
                    label ?? AppLocalizations.of(context).manageLeave,
                    style: AppTextStyles.body.copyWith(color: c.danger),
                  ),
                ),
                if (leaving) const ManageWorking(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
