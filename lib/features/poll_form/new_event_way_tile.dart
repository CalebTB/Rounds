import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// One of the New event sheet's two choices (MvpNew): a tile on `bg` with
/// the `outline` edge and `radius-md` corners, `space-4` inside and at
/// least two large buttons and `space-6` tall. At its top an `avatar-md`
/// circle on `surface` holds the [icon] in `text`, `space-2` over [title]
/// in `body-strong` and [detail] in `footnote`, `text-muted`, `space-1`
/// apart. The whole tile is [onTap]'s target.
///
/// It sits in an `AppTileGrid`, two to a row, or one each once a word
/// wouldn't fit half the sheet.
///
/// The board's icon is 20 points; the nearest icon token is `icon-sm`.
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
          color: c.bg,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
          border: Border.all(color: c.outline),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSizes.buttonLg * 2 + AppSpacing.space6,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space4),
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space1,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.space2),
                    child: SizedBox(
                      width: AppSizes.avatarMd,
                      height: AppSizes.avatarMd,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.surface,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: AppIcon(
                            icon,
                            size: AppSizes.iconSm,
                            color: c.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    title,
                    style: AppTextStyles.bodyStrong.copyWith(color: c.text),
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
