import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Settle up and Owed to you on their first load (Loading README,
/// Skeleton): the header's `avatar-lg` circle and its two lines, centred,
/// then one share's row in its group, laid out as the page lays them out.
///
/// It shows nothing for its first 300 ms. Screen readers hear "Loading"
/// once. Its blocks pulse together (`SkeletonPulse`).
class SettleSkeleton extends StatelessWidget {
  const SettleSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    const titles = ComponentAmounts.skeletonTitleWidths;
    const details = ComponentAmounts.skeletonDetailWidths;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        QuietStart(
          child: Semantics(
            container: true,
            liveRegion: true,
            label: strings.loadingLabel,
            child: ExcludeSemantics(
              child: ContentMargins(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.space4),
                      child: Column(
                        spacing: AppSpacing.space1,
                        children: [
                          const SkeletonBlock.circle(size: AppSizes.avatarLg),
                          Padding(
                            padding: const EdgeInsets.only(
                              top: AppSpacing.space2,
                            ),
                            child: SkeletonText(
                              style: AppTextStyles.callout,
                              widthFactor: details.first,
                            ),
                          ),
                          SkeletonText(
                            style: AppTextStyles.amount,
                            widthFactor: titles.last,
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: AppSpacing.space4),
                      child: AppListGroup(
                        children: [SkeletonRow(index: 0, avatar: false)],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
