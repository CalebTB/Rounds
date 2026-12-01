import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// A setting's row that can't be used now (MvpManage): the owner's Leave
/// group, "Transfer ownership first.", and Transfer ownership for an owner
/// alone in the group. Laid out as an `AppListRow` setting is, at least
/// `row-min` tall, with its [title] in `body` and `text-subtle` and
/// [detail] under it in `footnote` and `text-muted`, no chevron and no
/// tap, and heard as turned off.
///
/// The board leads Leave group with its icon on a `bg` tile; the app has
/// no such icon yet, so the row leads with its words.
class ManageOffRow extends StatelessWidget {
  const ManageOffRow({super.key, required this.title, required this.detail});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      enabled: false,
      child: RowHairline(
        hasLeading: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space4,
              vertical: AppSpacing.space2,
            ),
            child: Row(
              children: [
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
