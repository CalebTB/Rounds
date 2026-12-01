import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/date_tile/date_tile_label.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// A day at the top of Everyone's answers (MvpPollGrid): a date tile as
/// wide as its column, `space-1` taller than a standard tile is wide, on
/// `bg`, or on `mint-tint` with its label in `mint-ink` for a best day.
/// The label is the tile's word ("DEC", or the weekday within the week,
/// `dateTileLabel`) in `micro`, over the day in `date-day`.
///
/// Its column narrows below `date-tile` on a small phone with five days,
/// so when its words wouldn't fit, at the larger text sizes, they shrink
/// together to fit rather than spill or break.
class AnswersDayTile extends StatelessWidget {
  const AnswersDayTile({
    super.key,
    required this.day,
    required this.today,
    required this.best,
    required this.spoken,
  });

  final CalendarDay day;
  final CalendarDay today;
  final bool best;

  /// What a screen reader says for it: the full date.
  final String spoken;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final label = dateTileLabel(
      day: day,
      today: today,
      locale: Localizations.localeOf(context).toString(),
    );
    return Semantics(
      container: true,
      label: spoken,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSizes.dateTile + AppSpacing.space1,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: best ? c.mintTint : c.bg,
            borderRadius: BorderRadius.circular(AppRadii.radiusSm),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: AppTextStyles.micro.copyWith(
                      color: best ? c.mintInk : c.textMuted,
                    ),
                  ),
                  Text(
                    '${day.day}',
                    maxLines: 1,
                    softWrap: false,
                    style: AppTextStyles.dateDay.copyWith(color: c.text),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One person's answer to one day (MvpPollGrid): a `mint` circle with an
/// `on-mint` tick for Can, a `fill` circle with a `text-muted` cross for
/// Can't, both `avatar-xs` across, or a `footnote` dash in `text-subtle`
/// for no answer yet. A screen reader hears the word.
class AnswerMark extends StatelessWidget {
  const AnswerMark({super.key, required this.vote});

  /// True for Can, false for Can't, null for no answer yet.
  final bool? vote;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final mark = switch (vote) {
      null => Text(
        strings.pollAnswersNoAnswerMark,
        maxLines: 1,
        softWrap: false,
        style: AppTextStyles.footnote.copyWith(color: c.textSubtle),
      ),
      final can => SizedBox(
        width: AppSizes.avatarXs,
        height: AppSizes.avatarXs,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: can ? c.mint : c.fill,
          ),
          child: Center(
            child: AppIcon(
              can ? AppIcons.check : AppIcons.close,
              color: can ? c.onMint : c.textMuted,
              // The board's 14 and 12 point tick and cross, the same
              // amounts as a choice's tick and a tile's remove cross.
              size: can
                  ? ComponentAmounts.choiceTickIcon
                  : ComponentAmounts.tileRemoveIcon,
            ),
          ),
        ),
      ),
    };
    return Semantics(
      label: switch (vote) {
        null => strings.pollAnswersNoAnswer,
        true => strings.pollAnswersCan,
        false => strings.pollAnswersCant,
      },
      excludeSemantics: true,
      child: FittedBox(fit: BoxFit.scaleDown, child: mark),
    );
  }
}

/// A day's total under the grid (MvpPollGrid's "Can make it" row): the
/// count in `callout-strong`, `mint-ink` on a best day and `text` on the
/// rest, shrinking to fit its column at the larger text sizes.
class AnswersTotal extends StatelessWidget {
  const AnswersTotal({super.key, required this.count, required this.best});

  final int count;
  final bool best;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Semantics(
      label: strings.pollAnswersTotalSpoken(count),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '$count',
          maxLines: 1,
          softWrap: false,
          style: AppTextStyles.calloutStrong.copyWith(
            color: best ? c.mintInk : c.text,
          ),
        ),
      ),
    );
  }
}
