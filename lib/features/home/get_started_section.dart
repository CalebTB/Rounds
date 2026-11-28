import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'joined_line.dart';
import 'new_group_progress.dart';
import 'step_marker.dart';
import 'step_row.dart';

/// Home's "Get started" for a new group (MvpHomeNew, MvpHomeNewJoined): the
/// `title-2` heading, the two steps in order, and the footnote under them.
///
/// Just you: step 1 has the plum 1, "Send them the group code." and the
/// coral Invite. Once anyone else is in it is ticked, names who is in, and
/// offers Invite more; step 2's circle turns plum. Both Invite buttons open
/// Invite to group on the Crew tab.
///
/// Step 2's Start shows but is disabled until Create event comes in
/// Sprint 2 (decision 8). Its tone is already set for then: `fill` while
/// step 1 is open, the coral main action once it is ticked.
class GetStartedSection extends StatelessWidget {
  const GetStartedSection({super.key, required this.progress});

  final NewGroupProgress progress;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final invited = progress.invited;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            AppSpacing.space6,
            AppSpacing.space1,
            AppSpacing.space2,
          ),
          child: Semantics(
            header: true,
            child: Text(
              strings.homeNewGetStarted,
              style: AppTextStyles.title2.copyWith(color: c.text),
            ),
          ),
        ),
        AppListGroup(
          children: [
            StepRow(
              marker: invited
                  ? StepMarker.done(doneLabel: strings.homeNewInviteDone)
                  : const StepMarker.number(1, current: true),
              title: strings.homeNewInviteTitle,
              note: invited
                  ? joinedLine(strings, [
                      for (final friend in progress.friends) friend.firstName,
                    ])
                  : strings.homeNewInviteNote,
              action: AppButton(
                label: invited
                    ? strings.homeNewInviteMore
                    : strings.homeNewInvite,
                size: AppButtonSize.small,
                tone: invited ? AppButtonTone.secondary : AppButtonTone.accent,
                onPressed: () => context.go(AppRoutes.crewInvite),
              ),
            ),
            StepRow(
              marker: StepMarker.number(2, current: invited),
              title: strings.homeNewEventTitle,
              note: strings.homeNewEventNote,
              action: AppButton(
                label: strings.homeNewStart,
                size: AppButtonSize.small,
                tone: invited ? AppButtonTone.accent : AppButtonTone.secondary,
                onPressed: null,
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space4,
            AppSpacing.space4,
            AppSpacing.space4,
            0,
          ),
          child: Text(
            invited
                ? strings.homeNewFootnoteJoined
                : strings.homeNewFootnoteSolo,
            textAlign: TextAlign.center,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ),
      ],
    );
  }
}
