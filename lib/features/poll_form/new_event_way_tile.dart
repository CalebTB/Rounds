import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// One of the New event sheet's two choices in the new sheet look
/// (V2LookNew): a `surface` tile with the text boxes' 2px `fill` edge and
/// `radius-md` corners, `space-3` inside and at least `row-min` tall. A
/// plain `icon-sm` [icon] in `text-muted` sits beside the [title] in
/// `body-strong`, `space-2` apart, and the [detail] goes under them in
/// `footnote`, `text-muted`, `space-1` down, at the full width. The whole
/// tile is [onTap]'s target, and it only squeezes: a tap opens the next
/// screen (Motion 19).
///
/// It sits in an `AppTileGrid`, two to a row, or one each once a word
/// wouldn't fit half the sheet. On a narrow phone the title wraps beside
/// the icon.
class NewEventWayTile extends StatelessWidget {
  const NewEventWayTile({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final AppIcons icon;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      semanticLabel: '$title\n$detail',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
          border: Border.all(color: c.fill, width: Hairlines.ring),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space3),
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space1,
                children: [
                  Row(
                    spacing: AppSpacing.space2,
                    children: [
                      AppIcon(icon, size: AppSizes.iconSm, color: c.textMuted),
                      Expanded(
                        child: Text(
                          title,
                          style: AppTextStyles.bodyStrong.copyWith(
                            color: c.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    detail,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
