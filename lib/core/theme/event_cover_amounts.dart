import 'generated/app_sizes.dart';
import 'generated/app_spacing.dart';

/// The amounts an event's cover is drawn with, where no token names them
/// (the "Rounds · Photos" canvas; Motions 59, 61 and 62). Each is named
/// once here with its board.
///
/// Every one is a height the picture is given; its width is the room's.
/// Any photo fills any of them from its own middle (V2CoverFits), so none
/// of them cuts a word.
abstract final class EventCoverAmounts {
  /// The picture at the top of Home's Up next card (V2HomeUpNextCover,
  /// `height: 160px`).
  static const double upNext = 160;

  /// The picture at the top of a past event's card and of Home's Last
  /// weekend card (V2EventsPastCover, V2HomeCover, `height: 132px`).
  static const double pastCard = 132;

  /// The small picture at the end of an event's row: as wide as the date
  /// tile, and as tall (V2EventsCovers, `height: calc(var(--date-tile) +
  /// var(--space-1))`).
  static const double rowWidth = AppSizes.dateTile;
  static const double rowHeight = AppSizes.dateTile + AppSpacing.space1;

  /// How far the picture at the top of an event comes down under the
  /// phone's own status bar (V2EventCoverUpcoming, `height: 220px` with
  /// the artboard's 54 of status bar).
  static const double eventUnderStatus = 166;

  /// The picture in the card over the photos to pick a cover from
  /// (V2CoverPick, `height: 168px`).
  static const double pickCard = 168;

  /// The ring round the picked photo, and the white line inside it
  /// (V2CoverPick, `inset 0 0 0 4px`, then `6px`).
  static const double pickedRing = 4;
  static const double pickedRingInner = 2;

  /// The white line round the picked photo's tick, and the tick
  /// (V2CoverPick, `0 0 0 2px`, `width="14"`).
  static const double pickedTickEdge = 2;
  static const double pickedTick = 14;

  /// A picked cover pops into its row from this scale (Motion 62,
  /// `scale(.6)`).
  static const double popFrom = 0.6;
}
