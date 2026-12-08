import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// A circle, or Edit circle, on its way (Loading README, Skeleton): the
/// name's line in `title-1`, the line under it, then a list of people, in
/// the screen's margins. Nothing shows for the first moment
/// (`QuietStart`).
class CircleSkeleton extends StatelessWidget {
  const CircleSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    const widths = ComponentAmounts.skeletonTitleWidths;
    return QuietStart(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: [
          ContentMargins(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.space1,
                    AppSpacing.space2,
                    AppSpacing.space1,
                    AppSpacing.space1,
                  ),
                  child: SkeletonText(
                    style: AppTextStyles.title1,
                    widthFactor: widths.first,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.space1,
                    0,
                    AppSpacing.space1,
                    AppSpacing.space4,
                  ),
                  child: SkeletonText(
                    style: AppTextStyles.footnote,
                    widthFactor: widths.last,
                  ),
                ),
                const SkeletonList(details: false),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
