import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// Group settings while its first load runs (Loading README, Skeleton):
/// the header's mark and its two lines as blocks, then the settings rows
/// and the member rows, shown only once the wait passes the quiet start.
/// Screen readers hear "Loading" once. It can't know yet whether the
/// person owns the group, so it holds the member's two settings rows and
/// a few people.
class ManageSkeleton extends StatelessWidget {
  const ManageSkeleton({super.key});

  static const _settingsRows = 2;
  static const _memberRows = 3;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: ContentMargins(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const QuietStart(child: ExcludeSemantics(child: _Header())),
                const SkeletonList(
                  rows: _settingsRows,
                  avatars: false,
                  details: false,
                ),
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space5),
                  child: const SkeletonList(rows: _memberRows),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The header on its way: the mark's rounded square, `space-4` before the
/// name's `title-1` line and the owner's `callout` line.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space3,
        AppSpacing.space1,
        AppSpacing.space4,
      ),
      child: Row(
        spacing: AppSpacing.space4,
        children: [
          const SkeletonBlock(
            height: AppSizes.avatarLg,
            width: AppSizes.avatarLg,
            radius: AppRadii.radiusLg,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SkeletonText(
                  style: AppTextStyles.title1,
                  widthFactor: ComponentAmounts.skeletonTitleWidths.first,
                ),
                SkeletonText(
                  style: AppTextStyles.callout,
                  widthFactor: ComponentAmounts.skeletonDetailWidths.first,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
