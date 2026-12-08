import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// "Circles" on its way, on the Crew skeleton (`CrewCircles`): its heading
/// as a block, then one tile's shape, laid out as the real grid lays the
/// New circle tile, half the width, or the whole width at large text
/// sizes (`AppTileGrid`).
///
/// It can't know how many circles there are: none or one lands as tall;
/// more add a row of tiles each two, and move Members down. Screen readers
/// skip it; the Crew skeleton says "Loading" once.
class CrewCirclesSkeleton extends StatelessWidget {
  const CrewCirclesSkeleton({super.key});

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
