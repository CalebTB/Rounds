import 'package:material_ui/material_ui.dart';

import '../../clock/calendar_day.dart';
import '../../theme/theme.dart';
import 'date_tile_label.dart';

/// The two date tiles (DateTile README, Sizes).
enum DateTileSize {
  /// `date-tile` wide, `radius-sm`, the day in `date-day`: event cards and
  /// rows, such as the Events tab's.
  standard,

  /// `date-tile-lg` wide, `radius-md`, the day in `date-day-lg`: the Up
  /// next card on Home.
  large,
}

/// Where an event stands for the person looking, which is all a date tile
/// takes its tone from (DateTile README, "The tone comes from the event's
/// state, not from you").
enum DateTileState {
  /// An event you have answered: `bg` ground, `text` day, `text-muted`
  /// label.
  answered,

  /// The next event: `coral` ground, `on-coral` day and label. Only the
  /// soonest event, and only once on a screen.
  upNext,

  /// An event waiting on your answer: `coral-tint` ground, `coral-ink`
  /// label, `text` day.
  waitingOnYou,

  /// An event that is over or cancelled: `fill` ground, `text-muted` day
  /// and label (DateTile README, Past; MvpEvents' cancelled card).
  past;

  /// The state of an event that is or isn't the screen's [upNext] and that
  /// you have or haven't [answered]. Up next wins: the soonest event is
  /// coral whatever your answer, as on Home and the Events tab.
  static DateTileState forEvent({
    required bool upNext,
    required bool answered,
  }) => upNext
      ? DateTileState.upNext
      : answered
      ? DateTileState.answered
      : DateTileState.waitingOnYou;
}

/// The small calendar square that leads every event: a `micro` label over
/// the day number (DateTile README). Give it the event's [day] and [today],
/// both as this phone's calendar has them, and it works out its label
/// (`dateTileLabel`); give it the event's [state] and it picks its tone.
///
/// It is at least its size's width wide and 4 points taller, and grows
/// with the text, wider and taller, so the day number never clips at the
/// largest text size. It always sits on `surface`: on `bg`, put it in a
/// card first.
///
/// Screen readers skip it: the card's own words say the full date.
class DateTile extends StatelessWidget {
  const DateTile({
    super.key,
    required this.day,
    required this.today,
    required this.state,
    this.size = DateTileSize.standard,
  });

  /// The event's day on this phone's calendar (`EventStart.dayIn`).
  final CalendarDay day;

  /// Today on this phone's calendar (`PhoneToday.day`).
  final CalendarDay today;

  final DateTileState state;
  final DateTileSize size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (ground, dayInk, labelInk) = switch (state) {
      DateTileState.answered => (c.bg, c.text, c.textMuted),
      DateTileState.upNext => (c.coral, c.onCoral, c.onCoral),
      DateTileState.waitingOnYou => (c.coralTint, c.text, c.coralInk),
      DateTileState.past => (c.fill, c.textMuted, c.textMuted),
    };
    final large = size == DateTileSize.large;
    final width = large ? AppSizes.dateTileLg : AppSizes.dateTile;
    final label = dateTileLabel(
      day: day,
      today: today,
      locale: Localizations.localeOf(context).toString(),
    );
    return ExcludeSemantics(
      child: ConstrainedBox(
        // The token is the width; the tile is `space-1` taller (the boards'
        // `min-height: calc(var(--date-tile) + var(--space-1))`).
        constraints: BoxConstraints(
          minWidth: width,
          minHeight: width + AppSpacing.space1,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ground,
            borderRadius: BorderRadius.circular(
              large ? AppRadii.radiusMd : AppRadii.radiusSm,
            ),
          ),
          // Room inside the edge once the text outgrows the tile; at the
          // default size the tile's own width and height leave more.
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space1),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: AppTextStyles.micro.copyWith(color: labelInk),
                ),
                Text(
                  '${day.day}',
                  maxLines: 1,
                  softWrap: false,
                  style:
                      (large ? AppTextStyles.dateDayLg : AppTextStyles.dateDay)
                          .copyWith(color: dayInk),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
