import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// A bring list tile's × (MvpBringHost): an `avatar-xs` `fill` circle with
/// the cross in `text-muted`, `space-2` in from the tile's top corner,
/// inside a `tap-min` target the corner holds. The circle stays its size;
/// only the target grows. A screen reader hears [label] ("Remove Turkey").
///
/// On a row ([centred]) the circle sits in the middle of its target
/// instead, beside the row's end.
///
/// The same badge as a wish list link tile's (`AppLinkTile`), which keeps
/// its own private.
class BringRemoveBadge extends StatelessWidget {
  const BringRemoveBadge({
    super.key,
    required this.label,
    required this.onTap,
    this.centred = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool centred;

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
        child: Align(
          alignment: centred
              ? AlignmentDirectional.center
              : AlignmentDirectional.topEnd,
          widthFactor: 1,
          heightFactor: 1,
          child: Padding(
            padding: centred
                ? EdgeInsets.zero
                : const EdgeInsetsDirectional.only(
                    top: AppSpacing.space2,
                    end: AppSpacing.space2,
                  ),
            child: SizedBox(
              width: AppSizes.avatarXs,
              height: AppSizes.avatarXs,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.fill,
                  shape: BoxShape.circle,
                ),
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
      ),
    );
  }
}
