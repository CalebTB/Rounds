import 'package:material_ui/material_ui.dart';

import '../../clock/calendar_day.dart';
import '../../theme/theme.dart';
import '../motion/kept_tween.dart';
import '../motion/reduce_motion.dart';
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
  past,

  /// The day a date poll's friends can make most so far: `mint-tint`
  /// ground, `mint-ink` label, `text` day (MvpPollHost's leading day;
  /// Sprint 7). The README's tones don't name it; the board draws it.
  mostCan,

  /// A birthday: `sunny-tint` ground, `sunny-ink` label, `text` day
  /// (DateTile README, Birthday; MvpHome's birthday row and the next
  /// birthday on MvpCrew; Sprint 8).
  birthday,

  /// A tile on a `bg` row: `surface` ground, `text` day, `text-muted`
  /// label (MvpExpenseEvent's event rows in the Which event? sheet; Sprint
  /// 10). The README's tones don't name it; the board draws it.
  raised;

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
/// When its [state] changes, as an event's does when you answer it on
/// Home, its colours ease there over `durationFast` (Motion 5's Home
/// card); its size never moves. With Reduce Motion on that is the fast
/// crossfade's length and curve.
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
    final tone = switch (state) {
      DateTileState.answered => (c.bg, c.text, c.textMuted),
      DateTileState.upNext => (c.coral, c.onCoral, c.onCoral),
      DateTileState.waitingOnYou => (c.coralTint, c.text, c.coralInk),
      DateTileState.past => (c.fill, c.textMuted, c.textMuted),
      DateTileState.mostCan => (c.mintTint, c.text, c.mintInk),
      DateTileState.birthday => (c.sunnyTint, c.text, c.sunnyInk),
      DateTileState.raised => (c.surface, c.text, c.textMuted),
    };
    // Colours only ease, never its size: Motion 5's Home card, the
    // board's `transition: background, color var(--duration-fast) ease`,
    // on `easeSettle`, the token nearest CSS's `ease`.
    final ease = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    return KeptTween<(Color, Color, Color)>(
      tween: _ToneTween(end: tone),
      duration: ease.duration,
      curve: ease.curve,
      builder: (context, tone, _) => _face(context, tone.$1, tone.$2, tone.$3),
    );
  }

  Widget _face(
    BuildContext context,
    Color ground,
    Color dayInk,
    Color labelInk,
  ) {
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

/// A tile's ground, day and label colours, eased together.
class _ToneTween extends Tween<(Color, Color, Color)> {
  _ToneTween({super.end});

  @override
  (Color, Color, Color) lerp(double t) => (
    Color.lerp(begin!.$1, end!.$1, t)!,
    Color.lerp(begin!.$2, end!.$2, t)!,
    Color.lerp(begin!.$3, end!.$3, t)!,
  );
}
