import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/held_date_tile.dart';

/// A member's profile on its first load (Loading README, Skeleton): its
/// shape in `fill` blocks, laid out as `MemberPage` lays out MvpMember.
/// The `avatar-lg` circle beside the name's and the group line's lines,
/// then the birthday card with its date tile held at the widest a tile
/// can land and its two lines; and on someone else's profile ([money]),
/// the "Pay" and "Between you two" labels as blocks, each over a group of
/// one row, as `MemberMoney` lays them out.
///
/// It shows nothing for its first 300 ms. Screen readers hear "Loading"
/// once. Its blocks pulse together (`SkeletonPulse`).
class MemberSkeleton extends StatelessWidget {
  const MemberSkeleton({super.key, this.money = true});

  /// Whether the profile will have the money part: not on your own.
  final bool money;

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
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.space1,
                        AppSpacing.space3,
                        AppSpacing.space1,
                        0,
                      ),
                      child: Row(
                        spacing: AppSpacing.space4,
                        children: [
                          const SkeletonBlock.circle(size: AppSizes.avatarLg),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SkeletonText(
                                  style: AppTextStyles.title1,
                                  widthFactor: titles.first,
                                ),
                                SkeletonText(
                                  style: AppTextStyles.callout,
                                  widthFactor: details.first,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.space4),
                      child: AppCard(
                        child: Row(
                          spacing: AppSpacing.space3,
                          children: [
                            const HeldDateTile(),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SkeletonText(
                                    style: AppTextStyles.bodyStrong,
                                    widthFactor: titles.last,
                                  ),
                                  SkeletonText(
                                    style: AppTextStyles.footnote,
                                    widthFactor: details.last,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (money)
                      for (final (i, width) in [
                        details.first,
                        titles.last,
                      ].indexed)
                        Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.space5,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpacing.space2,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.space1,
                                ),
                                child: SkeletonText(
                                  style: AppTextStyles.overline,
                                  widthFactor: width,
                                ),
                              ),
                              AppListGroup(children: [SkeletonRow(index: i)]),
                            ],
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
