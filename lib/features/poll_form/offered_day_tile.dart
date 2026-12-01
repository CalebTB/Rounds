import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// One day in Start a poll's strip (MvpPollNew): a `date-tile-lg` tile on
/// `bg` with the `outline` edge and `radius-md` corners, the weekday in
/// `micro`, `text-muted`, in capitals over the day in `date-day-lg`; the
/// month under it in `caption`, `text-muted`, `space-1` below; and on its
/// top corner the remove badge.
///
/// The weekday is always the weekday here, never the month a date tile
/// shows for a day more than a week away: the month is the line under it.
///
/// The badge sits `space-2` past the tile's top and end, as the board
/// draws it (`top: calc(var(--space-2) * -1)`). That room is part of this
/// piece, `space-2` above and at the end of the tile, so the badge can be
/// tapped all over; the strip lays the pieces out with no gap of their
/// own, which leaves the boards' `space-2` between two tiles.
///
/// Like a date tile it is at least its size and grows with the text, so
/// the day never clips at the largest text size.
class OfferedDayTile extends StatelessWidget {
  const OfferedDayTile({super.key, required this.day, required this.onRemove});

  final CalendarDay day;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final fields = day.toDateTime();
    return Stack(
      children: [
        Padding(
          padding: offeredDayRoom,
          child: Semantics(
            container: true,
            label: strings.pollFormDay(fields),
            child: ExcludeSemantics(child: _Face(day: day)),
          ),
        ),
        PositionedDirectional(
          top: 0,
          end: 0,
          child: _RemoveBadge(
            label: strings.pollFormRemoveDay(fields),
            onTap: onRemove,
          ),
        ),
      ],
    );
  }
}

/// The room each piece of the strip keeps above and at the end of its
/// tile, for the remove badge.
const offeredDayRoom = EdgeInsetsDirectional.only(
  top: AppSpacing.space2,
  end: AppSpacing.space2,
);

/// The tile and the month under it.
class _Face extends StatelessWidget {
  const _Face({required this.day});

  final CalendarDay day;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final fields = day.toDateTime();
    final weekday = strings
        .pollFormTileWeekday(fields)
        .characters
        .take(ComponentAmounts.dateTileLabelLetters)
        .toString()
        .toUpperCase();
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space1,
      children: [
        ConstrainedBox(
          // The token is the width; the tile is `space-1` taller, as a
          // date tile is.
          constraints: const BoxConstraints(
            minWidth: AppSizes.dateTileLg,
            minHeight: AppSizes.dateTileLg + AppSpacing.space1,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.bg,
              borderRadius: BorderRadius.circular(AppRadii.radiusMd),
              border: Border.all(color: c.outline),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.space1),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    weekday,
                    maxLines: 1,
                    softWrap: false,
                    style: AppTextStyles.micro.copyWith(color: c.textMuted),
                  ),
                  Text(
                    '${day.day}',
                    maxLines: 1,
                    softWrap: false,
                    style: AppTextStyles.dateDayLg.copyWith(color: c.text),
                  ),
                ],
              ),
            ),
          ),
        ),
        Text(
          strings.pollFormTileMonth(fields),
          maxLines: 1,
          softWrap: false,
          style: AppTextStyles.caption.copyWith(color: c.textMuted),
        ),
      ],
    );
  }
}

/// The `avatar-xs` badge on `raised` with `shadow-control` and a cross in
/// `text-muted`, at the piece's top end, in a `tap-min` target that
/// reaches into the tile.
class _RemoveBadge extends StatelessWidget {
  const _RemoveBadge({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.tapMin,
          minHeight: AppSizes.tapMin,
        ),
        child: Align(
          alignment: AlignmentDirectional.topEnd,
          widthFactor: 1,
          heightFactor: 1,
          child: SizedBox(
            width: AppSizes.avatarXs,
            height: AppSizes.avatarXs,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.raised,
                shape: BoxShape.circle,
                boxShadow: context.shadows.shadowControl,
              ),
              child: Center(
                child: AppIcon(
                  AppIcons.close,
                  size: ComponentAmounts.tileRemoveIcon,
                  color: c.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
