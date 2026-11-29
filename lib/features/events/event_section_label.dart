import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';

/// The words over one of the Events tab's groups (MvpEvents): THIS WEEK,
/// DECEMBER, or JANUARY 2027 for a month in a later year, so it can't be
/// taken for this year's. In `overline`, uppercase, `text-muted`, `space-1`
/// in from the sides, `space-5` above and `space-2` below.
class EventSectionLabel extends StatelessWidget {
  const EventSectionLabel({super.key, required this.text});

  /// For [month], the first day of a month, or This week when null.
  factory EventSectionLabel.of(
    AppLocalizations strings, {
    Key? key,
    required CalendarDay? month,
    required CalendarDay today,
  }) => EventSectionLabel(key: key, text: sectionWords(strings, month, today));

  final String text;

  /// The heading's words, before they are put in upper case.
  static String sectionWords(
    AppLocalizations strings,
    CalendarDay? month,
    CalendarDay today,
  ) {
    if (month == null) return strings.eventsThisWeek;
    final first = month.toDateTime();
    return month.year == today.year
        ? strings.eventsMonth(first)
        : strings.eventsMonthOfYear(first);
  }

  /// How it is spaced (MvpEvents, `margin: var(--space-5) var(--space-1)
  /// var(--space-2)`).
  static const EdgeInsets padding = EdgeInsets.fromLTRB(
    AppSpacing.space1,
    AppSpacing.space5,
    AppSpacing.space1,
    AppSpacing.space2,
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Semantics(
        header: true,
        child: Text(
          text.toUpperCase(),
          style: AppTextStyles.overline.copyWith(
            color: context.colors.textMuted,
          ),
        ),
      ),
    );
  }
}
