import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/held_date_tile.dart';
import 'crew_birthdays.dart';

/// The Birthdays strip on its way (`CrewBirthdays`): its heading as a
/// block, then three cards' shapes, laid out as the real strip lays them,
/// three across or one per row at large text sizes (`AppTileGrid`).
///
/// Each card holds the room of the widest tile a birthday can have
/// (`HeldDateTile`), "You" on one line, and the longer of "Tomorrow" and
/// "in 300 days". It can't know the names: a name whose widest word is
/// wider than a third of the strip stacks the real cards where these sit
/// side by side. Screen readers skip it; the Crew skeleton says "Loading"
/// once.
class CrewBirthdaysSkeleton extends StatelessWidget {
  const CrewBirthdaysSkeleton({super.key});

  /// Days away for a three-digit countdown, as wide as most. Never shown.
  static const _threeDigits = 300;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    const titles = ComponentAmounts.skeletonTitleWidths;
    const details = ComponentAmounts.skeletonDetailWidths;
    final c = context.colors;
    final held = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        const HeldDateTile(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              strings.crewYou,
              maxLines: 1,
              style: AppTextStyles.bodyStrong.copyWith(color: c.text),
            ),
            Stack(
              children: [
                for (final days in const [1, _threeDigits])
                  Text(
                    strings.birthdayCountdown(days),
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
    return QuietStart(
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionHeading.skeleton(strings.birthdaysHeading),
            AppTileGrid(
              columns: CrewBirthdays.shown,
              tiles: [
                for (var i = 0; i < CrewBirthdays.shown; i++)
                  AppCard(
                    child: HeldPlace(
                      over: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpacing.space2,
                        children: [
                          const HeldDateTile(),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonText(
                                style: AppTextStyles.bodyStrong,
                                widthFactor: titles[i % titles.length],
                              ),
                              SkeletonText(
                                style: AppTextStyles.footnote,
                                widthFactor: details[i % details.length],
                              ),
                            ],
                          ),
                        ],
                      ),
                      child: held,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
