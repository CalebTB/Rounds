import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'manage_row_icon.dart';

/// A setting's row that can't be used now (MvpManage): the owner's Leave
/// group, "Transfer ownership first.", and Transfer ownership for an owner
/// alone in the group. Laid out as an `AppListRow` setting is, at least
/// `row-min` tall, with its [title] in `body` and `text-subtle` and
/// [detail] under it in `footnote` and `text-muted`, no chevron and no
/// tap, and heard as turned off.
///
/// With [icon] it leads with it on a `bg` tile in `text-subtle`, as the
/// board draws Leave group; Transfer ownership has none.
class ManageOffRow extends StatelessWidget {
  const ManageOffRow({
    super.key,
    required this.title,
    required this.detail,
    this.icon,
  });

  final String title;
  final String detail;
  final AppIcons? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lead = icon;
    return Semantics(
      enabled: false,
      child: RowHairline(
        hasLeading: lead != null,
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
                if (lead != null) ManageRowIcon(lead, ink: c.textSubtle),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.body.copyWith(color: c.textSubtle),
                      ),
                      Text(
                        detail,
                        style: AppTextStyles.footnote.copyWith(
                          color: c.textMuted,
                        ),
                      ),
                    ],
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
