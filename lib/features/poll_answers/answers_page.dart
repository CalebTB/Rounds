import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'answers_grid.dart';
import 'answers_table.dart';
import 'answers_words.dart';

/// Everyone's answers' one scroll (MvpPollGrid): "Everyone's answers" in
/// `title-1`, `space-2` under the top bar, then "7 of 8 have answered.
/// Saturday is ahead." in `footnote` and `text-muted`, and `space-4` under
/// it the grid (`AnswersGrid`). The words sit `space-1` in from the
/// screen's margins, as the board draws them.
///
/// The grid scrolls sideways only for a poll with more days than fit
/// across, a Rounds+ group's (V2DaysTenGrid): its days slide and its names
/// stay put. The page scrolls down when the people outgrow the screen, at
/// the larger text sizes or in a big group.
class AnswersPage extends StatelessWidget {
  const AnswersPage({
    super.key,
    required this.table,
    required this.today,
    required this.zone,
  });

  final AnswersTable table;
  final CalendarDay today;
  final PhoneTimeZone zone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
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
                  AppSpacing.space1,
                ),
                child: Semantics(
                  container: true,
                  header: true,
                  child: OneWordFits(
                    strings.pollAnswersTitle,
                    style: AppTextStyles.title1.copyWith(color: c.text),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space1,
                  0,
                  AppSpacing.space1,
                  AppSpacing.space4,
                ),
                child: WidestWordFits(
                  child: Text(
                    strings.pollAnswersSummary(table, zone: zone),
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ),
              ),
              AnswersGrid(
                table: table,
                timeLine: strings.pollAnswersTimeLine(
                  table,
                  zone,
                  twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
                ),
                timeAlone: strings.pollAnswersTimeAlone(
                  table,
                  zone,
                  twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
                ),
                today: today,
                zone: zone,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
