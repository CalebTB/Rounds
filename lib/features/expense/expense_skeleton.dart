import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// A cost on its first load (Loading README, Skeleton): its shape in
/// `fill` blocks, laid out as `ExpenseView` lays out MvpExpense. The
/// title's and the detail's lines, the hero card with the amount's line
/// and the split's, then Who's in as skeleton rows.
///
/// It shows nothing for its first 300 ms. Screen readers hear "Loading"
/// once, from the rows. Its blocks pulse together (`SkeletonPulse`).
class ExpenseSkeleton extends StatelessWidget {
  const ExpenseSkeleton({super.key});

  /// Enough rows for a cost split a few ways.
  static const _rows = 4;

  @override
  Widget build(BuildContext context) {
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
                          widthFactor: titles.first,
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
                          style: AppTextStyles.callout,
                          widthFactor: details.last,
                        ),
                      ),
                      AppCard(
                        kind: AppCardKind.hero,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SkeletonText(
                              style: AppTextStyles.amount,
                              widthFactor: details.first,
                            ),
                            SkeletonText(
                              style: AppTextStyles.callout,
                              widthFactor: titles.first,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.space5),
                child: SkeletonList(rows: _rows, details: false),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
