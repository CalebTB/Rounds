import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/list_row/row_hairline.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Home on its first load, under the large title: the shape of a new
/// group's Home in `fill` blocks (Loading README, Skeleton), the group's
/// card, the Get started heading and its two steps, each as tall as what
/// replaces it. The card's last line can be either of two, so it is as
/// tall as the taller.
///
/// It shows nothing for its first 300 ms. Screen readers hear "Loading"
/// once. It holds still until Home's loading board comes in Sprint 2.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    const titles = ComponentAmounts.skeletonTitleWidths;
    const details = ComponentAmounts.skeletonDetailWidths;
    return QuietStart(
      child: Semantics(
        container: true,
        liveRegion: true,
        label: AppLocalizations.of(context).loadingLabel,
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              AppCard(
                kind: AppCardKind.hero,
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
                            style: AppTextStyles.overline,
                            widthFactor: details.first,
                          ),
                          SkeletonText(
                            style: AppTextStyles.title2,
                            widthFactor: titles.first,
                          ),
                          const _SkeletonCardLine(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space1,
                  AppSpacing.space6,
                  AppSpacing.space1,
                  AppSpacing.space2,
                ),
                child: SkeletonText(
                  style: AppTextStyles.title2,
                  widthFactor: details.first,
                ),
              ),
              const AppListGroup(
                children: [_SkeletonStep(index: 0), _SkeletonStep(index: 1)],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A step on its way, laid out like `StepRow`: its circle, a title line
/// and a note line, with `space-3` above and below.
class _SkeletonStep extends StatelessWidget {
  const _SkeletonStep({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    const titles = ComponentAmounts.skeletonTitleWidths;
    const details = ComponentAmounts.skeletonDetailWidths;
    return RowHairline(
      hasLeading: true,
      child: ConstrainedBox(
        // At least as tall as the step's button target, which reaches into
        // the space above and below the words, as the real row.
        constraints: BoxConstraints(
          minHeight: math.max(AppSizes.rowMin, AppSizes.tapMin),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space3,
          ),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              const SkeletonBlock.circle(size: AppSizes.avatarSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SkeletonText(
                      style: AppTextStyles.bodyStrong,
                      widthFactor: titles[index % titles.length],
                    ),
                    SkeletonText(
                      style: AppTextStyles.footnote,
                      widthFactor: details[index % details.length],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The card's last line on its way. It is drawn as "Just you so far", a
/// `callout` line, and is as tall as the taller of that and the friends-in
/// line, `space-1` under the name with the `avatar-xs` stack and a
/// `footnote` beside it, so neither pushes the steps down when it lands.
class _SkeletonCardLine extends StatelessWidget {
  const _SkeletonCardLine();

  @override
  Widget build(BuildContext context) {
    const details = ComponentAmounts.skeletonDetailWidths;
    return Stack(
      children: [
        SkeletonText(style: AppTextStyles.callout, widthFactor: details.last),
        Visibility(
          visible: false,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space1),
            child: Row(
              children: [
                SkeletonBlock.circle(size: AvatarSize.xs.box),
                Expanded(
                  child: SkeletonText(
                    style: AppTextStyles.footnote,
                    widthFactor: details.last,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
