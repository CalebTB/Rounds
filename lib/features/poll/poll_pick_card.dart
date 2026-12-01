import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'poll_day_row.dart';
import 'poll_view.dart';
import 'poll_words.dart';

/// The host's days, ranked (MvpPollHost): the most Can first, a tie
/// keeping the earlier day first, each with its count and Pick. The days
/// the most can make so far have the mint tile and "6 of 8 can · most so
/// far" in `mint-ink`; the first of them still to come has the `plum`
/// Pick, the rest the `fill` one.
///
/// Pick shows only on a day still to come on this phone (Caleb's decision
/// 4); a day already over keeps its row and count, in the past tile's
/// tone. While a pick is on its way every Pick rests ([picking]).
class PollPickCard extends StatelessWidget {
  const PollPickCard({
    super.key,
    required this.view,
    required this.today,
    required this.picking,
    required this.onPick,
  });

  final PollView view;
  final CalendarDay today;
  final bool picking;
  final ValueChanged<PollDayView> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final lead = view.ranked
        .where((day) => day.mostCan && day.stillToCome)
        .firstOrNull;
    return AppListGroup(
      children: [
        for (final day in view.ranked)
          PollDayRow(
            key: ValueKey(day.option.id),
            day: day.day,
            today: today,
            tone: !day.stillToCome
                ? DateTileState.past
                : day.mostCan
                ? DateTileState.mostCan
                : DateTileState.answered,
            count: strings.pollCountLine(
              day,
              view.memberCount,
              most: day.mostCan,
            ),
            countInk: day.mostCan ? c.mintInk : null,
            end: !day.stillToCome
                ? null
                : Semantics(
                    button: true,
                    enabled: !picking,
                    label: strings.pollPickLabel(
                      day.day.toDateTime(),
                      day.day.toDateTime(),
                    ),
                    onTap: picking ? null : () => onPick(day),
                    excludeSemantics: true,
                    child: AppButton(
                      label: strings.pollPick,
                      size: AppButtonSize.small,
                      tone: day == lead
                          ? AppButtonTone.primary
                          : AppButtonTone.secondary,
                      disabledKeepsTone: picking,
                      onPressed: picking ? null : () => onPick(day),
                    ),
                  ),
          ),
      ],
    );
  }
}
