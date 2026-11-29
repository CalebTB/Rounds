import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// A date tile on its way: a `fill` block in the tile's shape, held at the
/// size of the widest tile that can land, so nothing moves when it does
/// (Loading README, Skeleton).
///
/// A tile grows with the text, and its width is its label's or its day's.
/// So it holds a tile with a two-digit day under each of the twelve month
/// labels and each of the seven weekday labels, in the phone's own words:
/// the 28th of each month of a year, whose weekdays fall on all seven.
class HeldDateTile extends StatelessWidget {
  const HeldDateTile({super.key, this.size = DateTileSize.standard});

  final DateTileSize size;

  /// A year whose 28ths fall on every weekday. Never shown.
  static const _anyYear = 2026;
  static const _twoDigitDay = 28;

  @override
  Widget build(BuildContext context) {
    final longAgo = CalendarDay(_anyYear - 1, DateTime.january, 1);
    return HeldPlace(
      // The held tiles' own size, which `HeldPlace` gives it.
      over: SkeletonBlock(
        height: double.infinity,
        radius: size == DateTileSize.large
            ? AppRadii.radiusMd
            : AppRadii.radiusSm,
      ),
      child: Stack(
        children: [
          for (var month = 1; month <= DateTime.monthsPerYear; month++)
            for (final today in [
              CalendarDay(_anyYear, month, _twoDigitDay),
              longAgo,
            ])
              DateTile(
                day: CalendarDay(_anyYear, month, _twoDigitDay),
                today: today,
                state: DateTileState.answered,
                size: size,
              ),
        ],
      ),
    );
  }
}
