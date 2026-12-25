import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// One circle on the Crew tab (V2CircleCrew), as a tile in the Circles
/// grid: `surface` with the `outline` edge and `radius-md` corners, at
/// least `date-tile-lg` tall, `space-3` at the sides and `space-2` above
/// and below. Its [name] in `body-strong` over "4 people" in `footnote`,
/// `text-muted`, so it is as tall as the New circle tile beside it
/// (Caleb, Dec 14: the board's row of faces made it taller, so the faces
/// show on the circle's own page instead).
///
/// The whole tile opens the circle ([onTap]); a screen reader hears it as
/// one button, the name and the count.
class CircleTile extends StatelessWidget {
  const CircleTile({
    super.key,
    required this.name,
    required this.count,
    required this.onTap,
  });

  final String name;

  /// How many are in the circle, as it says on the tile.
  final int count;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final c = context.colors;
    final countLine = strings.circlePeopleCount(count);
    return Pressable(
      onTap: onTap,
      semanticLabel: '$name, $countLine',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
          border: Border.all(color: c.outline),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.dateTileLg),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space3,
              vertical: AppSpacing.space2,
            ),
            child: ExcludeSemantics(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OneWordFits(
                    name,
                    style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                  ),
                  Text(
                    countLine,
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
