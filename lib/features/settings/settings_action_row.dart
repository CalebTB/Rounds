import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// Settings' Sign out and Delete account rows (MvpSettings): the [icon] on
/// its `bg` tile and the [title] in `body`, no chevron, since each opens a
/// sheet that asks first, at least `row-min` tall, the whole row the
/// target. [danger] puts both in `danger`, as Delete account.
///
/// The board leads them with their icons, where the ListRow README's
/// destructive row has none, so it is laid out here as an `AppListRow`
/// lays out a row with an icon tile.
class SettingsActionRow extends StatelessWidget {
  const SettingsActionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.danger = false,
  });

  final AppIcons icon;
  final String title;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ink = danger ? c.danger : c.text;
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
                ExcludeSemantics(child: AppRowIcon(icon, color: ink)),
                Expanded(
                  child: Text(
                    title,
                    style: AppTextStyles.body.copyWith(color: ink),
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
