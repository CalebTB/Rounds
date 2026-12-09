import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'crew_birthday_ground.dart';
import 'crew_birthdays.dart';

/// The Birthdays strip on its way (`CrewBirthdays`): its heading as a
/// block, then three tiles' shapes on the plain ground, laid out as the
/// real strip lays them, three across or one per row at large text sizes
/// (`AppTileGrid`).
///
/// Each tile holds the room of a wide date and the face beside it, "You"
/// on one line, and the longer of "Tomorrow" and "in 300 days". It can't
/// know the names: a name whose widest word is wider than a third of the
/// strip stacks the real tiles where these sit side by side. Screen
/// readers skip it; the Crew skeleton says "Loading" once.
class CrewBirthdaysSkeleton extends StatelessWidget {
  const CrewBirthdaysSkeleton({super.key});

  /// Days away for a three-digit countdown, as wide as most. Never shown.
  static const _threeDigits = 300;

  /// A wide month and day, for the date line's room. Never shown.
  static final _wideDate = DateTime(2000, 11, 28);

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    const titles = ComponentAmounts.skeletonTitleWidths;
    const details = ComponentAmounts.skeletonDetailWidths;
    final c = context.colors;
    Widget dateLine(Widget date) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.space1),
      child: Row(
        spacing: AppSpacing.space1,
        children: [
          Expanded(child: date),
          const SkeletonBlock.circle(size: AppSizes.avatarXs),
        ],
      ),
    );
    final held = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        dateLine(
          Text(
            strings.crewBirthdayDate(_wideDate),
            maxLines: 1,
            style: AppTextStyles.captionStrong,
          ),
        ),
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
                  CrewBirthdayGround(
                    soonest: false,
                    child: HeldPlace(
                      over: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          dateLine(
                            const SkeletonText(
                              style: AppTextStyles.captionStrong,
                              widthFactor: 0.5,
                            ),
                          ),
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
