import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/pressable.dart';

/// One choice in a sheet.
@immutable
class AppSheetAction {
  const AppSheetAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.detail,
    this.destructive = false,
  });

  final String label;
  final AppIcons icon;
  final VoidCallback onTap;

  /// An optional `footnote` line under the label.
  final String? detail;

  /// Label and icon in `danger`. Put it last.
  final bool destructive;
}

/// The choices in a sheet, as a stack of outlined tiles `space-1` apart:
/// `radius-md` on the outside of the stack, `radius-xs` where two meet
/// (Sheet README, Action tile). Never rows split by a hairline.
class AppSheetActions extends StatelessWidget {
  const AppSheetActions({super.key, required this.actions});

  final List<AppSheetAction> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space1,
      children: [
        for (var i = 0; i < actions.length; i++)
          _ActionTile(
            action: actions[i],
            first: i == 0,
            last: i == actions.length - 1,
          ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.action,
    required this.first,
    required this.last,
  });

  final AppSheetAction action;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ink = action.destructive ? c.danger : c.text;
    final detail = action.detail;
    return Pressable(
      onTap: action.onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.bg,
          border: Border.all(color: c.outline),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(first ? AppRadii.radiusMd : AppRadii.radiusXs),
            bottom: Radius.circular(
              last ? AppRadii.radiusMd : AppRadii.radiusXs,
            ),
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space3,
              vertical: AppSpacing.space2,
            ),
            child: Row(
              spacing: AppSpacing.space3,
              children: [
                SizedBox.fromSize(
                  size: const Size.square(AppSizes.avatarSm),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(AppRadii.radiusXs),
                    ),
                    child: Center(
                      child: AppIcon(
                        action.icon,
                        size: AppSizes.iconSm,
                        color: ink,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        action.label,
                        style: AppTextStyles.body.copyWith(color: ink),
                      ),
                      if (detail != null)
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
