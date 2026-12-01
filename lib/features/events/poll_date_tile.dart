import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';

/// The date tile of a date poll that has no day yet (MvpEvents' Game
/// night): the standard tile's shape on `sunny-tint`, the month of the
/// first day offered in `micro` and `sunny-ink`, uppercase, over a "?"
/// in `date-day` where the day goes.
///
/// It is at least `date-tile` wide and `space-1` taller, and grows with
/// the text, as `DateTile` does. Screen readers skip it: the card's words
/// say it is picking a day.
class PollDateTile extends StatelessWidget {
  const PollDateTile({super.key, required this.firstDay});

  /// The earliest day offered, on this phone's calendar; null leaves the
  /// month out.
  final CalendarDay? firstDay;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final first = firstDay;
    final month = first == null
        ? ''
        : DateFormat.MMM(Localizations.localeOf(context).toString())
              .format(first.toDateTime())
              .characters
              .take(ComponentAmounts.dateTileLabelLetters)
              .toString()
              .toUpperCase();
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.dateTile,
          minHeight: AppSizes.dateTile + AppSpacing.space1,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.sunnyTint,
            borderRadius: BorderRadius.circular(AppRadii.radiusSm),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space1),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  month,
                  maxLines: 1,
                  softWrap: false,
                  style: AppTextStyles.micro.copyWith(color: c.sunnyInk),
                ),
                Text(
                  strings.eventCardPollDay,
                  maxLines: 1,
                  softWrap: false,
                  style: AppTextStyles.dateDay.copyWith(color: c.text),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
