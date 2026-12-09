import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'circle_tile.dart';

/// "Circles" on its way, on the Crew skeleton (`CrewCircles`): its heading
/// as a block, then one tile's shape, laid out as the real grid lays the
/// New circle tile, half the width, or the whole width at large text
/// sizes (`AppTileGrid`).
///
/// It holds a tile for each of the [circles] the tab last showed for this
/// group (`circleCountsProvider`, Sprint 16.7), so a group with circles
/// doesn't push Members down when it lands. Before the tab has shown the
/// group once, it holds none: none or one lands as tall, and more add a
/// row of tiles each two. Screen readers skip it; the Crew skeleton says
/// "Loading" once.
class CrewCirclesSkeleton extends StatelessWidget {
  const CrewCirclesSkeleton({super.key, this.circles = 0});

  /// How many circle tiles to hold before the New circle tile.
  final int circles;

  /// A held tile's tap. Never called.
  static void _opensNothing() {}

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return QuietStart(
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionHeading.skeleton(strings.circlesHeading),
            AppTileGrid(
              tiles: [
                for (var i = 0; i < circles; i++)
                  HeldPlace(
                    over: const SkeletonBlock(
                      height: AppSizes.dateTileLg,
                      radius: AppRadii.radiusMd,
                    ),
                    child: CircleTile(
                      name: strings.circlesHeading,
                      count: 0,
                      people: const [],
                      onTap: _opensNothing,
                    ),
                  ),
                HeldPlace(
                  over: const SkeletonBlock(
                    height: AppSizes.dateTileLg,
                    radius: AppRadii.radiusMd,
                  ),
                  child: AppAddTile(
                    label: strings.circleNew,
                    onTap: _opensNothing,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
