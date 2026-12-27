import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../shared/photo_grid.dart';
import '../shared/photo_tile.dart';

/// The album while its first load runs (V2AlbumLoading), under the title:
/// two pills where the years will be, then three events on their way,
/// `space-6` apart, each a line of `headline`, a line of `footnote` and a
/// row of three squares, `space-2` apart. It shows once the wait passes
/// the quiet start, and screen readers skip it. It doesn't scroll: what
/// doesn't fit is cut at the bottom, as the board cuts it.
class AlbumSkeleton extends StatelessWidget {
  const AlbumSkeleton({super.key});

  static const _years = 2;
  static const _events = 3;

  @override
  Widget build(BuildContext context) {
    return QuietStart(
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // The pills scroll sideways once they are there; on their way
            // the ones that don't fit are cut the same.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              child: Row(
                spacing: AppSpacing.space2,
                children: [
                  for (var year = 0; year < _years; year++) const _YearPill(),
                ],
              ),
            ),
            for (var event = 0; event < _events; event++)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.space2,
                  children: [
                    SkeletonText(
                      style: AppTextStyles.headline,
                      widthFactor: ComponentAmounts.skeletonDetailWidths.first,
                    ),
                    SkeletonText(
                      style: AppTextStyles.footnote,
                      widthFactor: ComponentAmounts.skeletonDetailWidths.last,
                    ),
                    PhotoGrid(
                      tiles: [
                        for (var tile = 0; tile < PhotoAmounts.columns; tile++)
                          const PhotoTileSkeleton(),
                      ],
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

/// A year's pill on its way: a `fill` pill `button-sm` tall, as wide as a
/// year's.
class _YearPill extends StatelessWidget {
  const _YearPill();

  @override
  Widget build(BuildContext context) {
    // The room a year takes, held and never shown, so the pill is as wide
    // as the one that replaces it at any text size.
    return HeldPlace(
      over: const SkeletonBlock(
        height: AppSizes.buttonSm,
        radius: AppRadii.radiusPill,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.buttonSm),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(_year, maxLines: 1, style: AppTextStyles.label),
          ),
        ),
      ),
    );
  }

  /// Four digits, as a year has.
  static final _year = '0' * 4;
}
