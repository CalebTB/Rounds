import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The guest list on its first load (Loading README, Skeleton): the
/// title's line, the counts' line, and a part's heading over a group of
/// rows, each an avatar, a name and a second line, held as tall as the
/// tallest real row: one with a line ("Invited 5 days ago") and the
/// host's Nudge.
///
/// It shows nothing for its first 300 ms. Screen readers hear "Loading
/// who's coming" once. Its blocks pulse together (`SkeletonPulse`).
class GuestsSkeleton extends StatelessWidget {
  const GuestsSkeleton({super.key});

  /// About a screen of rows.
  static const _rows = 6;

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
                      AppSpacing.space1,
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
                        Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.space4,
                          ),
                          child: SkeletonText(
                            style: AppTextStyles.overline,
                            widthFactor: details.first,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space1),
                child: SkeletonList(
                  rows: _rows,
                  semanticLabel: strings.guestsLoadingLabel,
                  holds: AppListRow(
                    title: strings.guestsYou,
                    subtitle: strings.guestsInvited(5),
                    leading: AppAvatar(
                      name: strings.guestsYou,
                      color: AvatarColor.forJoinOrder(0),
                    ),
                    // The host's No reply yet rows end in Nudge, which goes
                    // under the words at the largest text.
                    trailing: const NudgeButton(
                      state: NudgeButtonState.ready,
                      onPressed: null,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
