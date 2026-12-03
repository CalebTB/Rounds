import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'calendar_feed_heading.dart';

/// Calendar feed on its first load (Loading README, Skeleton), laid out
/// as `CalendarFeedView` lays out MvpCalFeed: the title and its line, which
/// are the app's own words, then the link row as a skeleton row, the two
/// buttons as `fill` blocks, and What's in it as two skeleton rows.
///
/// The skeleton parts show nothing for their first 300 ms. Screen readers
/// hear "Loading" once, from the rows. Its blocks pulse together.
class CalendarFeedSkeleton extends StatelessWidget {
  const CalendarFeedSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CalendarFeedHeading(),
              const SkeletonList(rows: 1),
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.space3),
                child: QuietStart(
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.space2,
                      children: [
                        SkeletonBlock(
                          height: AppSizes.buttonLg,
                          radius: AppRadii.radiusMd,
                        ),
                        SkeletonBlock(
                          height: AppSizes.buttonLg,
                          radius: AppRadii.radiusMd,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.space2,
                  children: [
                    AppSectionHeading.skeleton(strings.calendarFeedWhatsIn),
                    // "Loading" is heard once, from the link's row.
                    const ExcludeSemantics(
                      child: SkeletonList(rows: 2, avatars: false),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
