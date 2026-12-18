import 'package:material_ui/material_ui.dart';

import '../../../core/clock/calendar_day.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../birthday_models.dart';
import 'birthday_plan_words.dart';
import 'plan_rows.dart';

/// A friend's birthday plan in one scroll (V2BdayPlan, V2BdayPlanAfter;
/// Builds 8 and 20): their face, `avatar-lg`, `space-4` before "Priya's
/// birthday" in `title-1` over "Tuesday, Dec 15 · in 2 weeks" in
/// `callout` and `text-muted`, `space-2` under the top bar and `space-1`
/// in from the margins, the face going above the words once the title's
/// widest word wouldn't fit beside it (`TextAndEnd`); then a note in `footnote` and `text-muted`,
/// `space-4` under it: who can see the page, or once the card has gone
/// out (or the day went by with nobody signed), how long the plan stays
/// open; then the plan's rows (`birthdayPlanRows`), each `space-3` under
/// the one before.
class BirthdayPlanPage extends StatelessWidget {
  const BirthdayPlanPage({
    super.key,
    required this.plan,
    required this.today,
    required this.groupName,
  });

  final BirthdayPlan plan;

  /// Today on this phone's calendar.
  final CalendarDay today;

  /// The group's name, for "Everyone in The Usuals can see this page";
  /// null while it is read.
  final String? groupName;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final after = plan.sent || today.isAfter(plan.birthday);
    final lastDay = birthdayPlanLastDay(plan).toDateTime();
    final group = groupName;
    final note = !after
        ? (group == null
              ? null
              : strings.birthdayPlanWhoSees(group, plan.personName))
        : plan.sent
        ? strings.birthdayPlanAfterSent(plan.personName, lastDay)
        : strings.birthdayPlanAfterNone(plan.personName, lastDay);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space1,
                  AppSpacing.space2,
                  AppSpacing.space1,
                  0,
                ),
                child: TextAndEnd(
                  endLeads: true,
                  endMaxShare: null,
                  beside: AppSpacing.space4,
                  underGap: AppSpacing.space3,
                  end: AppAvatar(
                    name: plan.personName,
                    color: AvatarColor.forPerson(plan.personId),
                    personId: plan.personId,
                    size: AvatarSize.lg,
                  ),
                  text: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        header: true,
                        child: WidestWordFits(
                          child: Text(
                            strings.birthdayPlanTitle(plan.personName),
                            style: AppTextStyles.title1.copyWith(
                              color: c.text,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        strings.birthdayPlanLine(plan, today),
                        style: AppTextStyles.callout.copyWith(
                          color: c.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Held while the group's name is read, so the rows don't
              // move when it comes.
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space1,
                  AppSpacing.space4,
                  AppSpacing.space1,
                  AppSpacing.space1,
                ),
                child: Text(
                  note ?? '',
                  style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                ),
              ),
              for (final row in birthdayPlanRows)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space3),
                  child: row(context, plan),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
