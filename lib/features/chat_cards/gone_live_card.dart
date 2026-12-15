import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// A card whose plan is gone (V2ChatCardGone; Chat piece 5, Builds 6):
/// dimmed, with a struck-through calendar on an `avatar-md` `fill` tile,
/// who made it in `caption`, its name struck through in `headline`, and
/// [why] in `footnote` ("Cancelled. Nothing to answer any more."). Nothing
/// on it can be tapped.
class GoneLiveCard extends StatelessWidget {
  const GoneLiveCard({
    super.key,
    required this.maker,
    required this.title,
    required this.why,
  });

  final String maker;
  final String title;
  final String why;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Opacity(
      opacity: ChatCardAmounts.closedOpacity,
      child: AppCard(
        kind: AppCardKind.hero,
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(color: c.fill, shape: BoxShape.circle),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: AppSizes.avatarMd,
                  minHeight: AppSizes.avatarMd,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: AppIcon(
                    AppIcons.calendarOff,
                    color: c.textMuted,
                    size: LiveCardAmounts.goneIcon,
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
                    maker,
                    style: AppTextStyles.caption.copyWith(color: c.textMuted),
                  ),
                  Text(
                    title,
                    style: AppTextStyles.headline.copyWith(
                      color: c.text,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: c.textSubtle,
                    ),
                  ),
                  Text(
                    why,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
