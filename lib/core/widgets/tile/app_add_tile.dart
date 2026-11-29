import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/pressable.dart';

/// The tile at the end of a short list of tiles that adds one more, such
/// as "Add a link" on a wish list (MvpSantaIn; screen build notes, set 9:
/// "the Add tile at the end"). It sits in the same `AppTileGrid` as the
/// tiles it adds to.
///
/// `fill` with `radius-md` corners and no edge, at least `date-tile-lg`
/// tall, `space-3` at the sides: the plus at `icon-sm` and [label] in
/// `callout-strong`, `space-1` apart, in the middle. The words wrap under
/// the plus's line rather than break when they don't fit beside it. The
/// whole tile is [onTap]'s target.
class AppAddTile extends StatelessWidget {
  const AppAddTile({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.fill,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.dateTileLg),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space3,
              vertical: AppSpacing.space2,
            ),
            child: Center(
              child: ExcludeSemantics(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.space1,
                  children: [
                    AppIcon(
                      AppIcons.plus,
                      size: AppSizes.iconSm,
                      color: c.text,
                    ),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.calloutStrong.copyWith(
                        color: c.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
