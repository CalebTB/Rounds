import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'manage_row_icon.dart';

/// A member's Leave group row (MvpManageMember): the leave icon on its
/// `bg` tile and "Leave group" in `body`, both in `danger`, no chevron, at
/// least `row-min` tall, the whole row the target. It asks first.
///
/// The board leads it with its icon, where the ListRow README's
/// destructive row has none, so it is laid out here as an `AppListRow`
/// lays out a row with an icon tile.
class ManageLeaveRow extends StatelessWidget {
  const ManageLeaveRow({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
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
                ManageRowIcon(AppIcons.leave, ink: c.danger),
                Expanded(
                  child: Text(
                    AppLocalizations.of(context).manageLeave,
                    style: AppTextStyles.body.copyWith(color: c.danger),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
