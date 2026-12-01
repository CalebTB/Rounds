import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Everyone's answers on its first load (Loading README, Skeleton): the
/// title's line and the summary's line, then a `surface` card of rows,
/// each a face and a name, about a group's worth.
///
/// It shows nothing for its first 300 ms. Screen readers hear "Loading
/// everyone's answers" once. Its blocks pulse together (`SkeletonPulse`).
class AnswersSkeleton extends StatelessWidget {
  const AnswersSkeleton({super.key});

  /// About a group's worth of people.
  static const _rows = 7;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    const titles = ComponentAmounts.skeletonTitleWidths;
    const details = ComponentAmounts.skeletonDetailWidths;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              QuietStart(
                child: ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.space1,
                      AppSpacing.space2,
                      AppSpacing.space1,
                      AppSpacing.space4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.space1,
                      children: [
                        SkeletonText(
                          style: AppTextStyles.title1,
                          widthFactor: titles.first,
                        ),
                        SkeletonText(
                          style: AppTextStyles.footnote,
                          widthFactor: details.last,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SkeletonList(
                rows: _rows,
                details: false,
                semanticLabel: strings.pollAnswersLoadingLabel,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
