import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// A bring list row's × (MvpBringHost): an `avatar-xs` `fill` circle with
/// the cross in `text-muted`, in the middle of a `tap-min` target at the
/// row's end. The circle stays its size; only the target grows. A screen
/// reader hears [label] ("Remove Turkey").
///
/// The same badge as a wish list link tile's (`AppLinkTile`), which keeps
/// its own private.
class BringRemoveBadge extends StatelessWidget {
  const BringRemoveBadge({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.tapMin,
          minHeight: AppSizes.tapMin,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: SizedBox(
            width: AppSizes.avatarXs,
            height: AppSizes.avatarXs,
            child: DecoratedBox(
              decoration: BoxDecoration(color: c.fill, shape: BoxShape.circle),
              child: Center(
                child: AppIcon(
                  AppIcons.close,
                  size: ComponentAmounts.tileRemoveIcon,
                  color: c.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
