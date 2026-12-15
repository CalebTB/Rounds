import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import 'circle.dart';
import 'circle_people.dart';
import 'circle_tile.dart';

/// "Circles" on the Crew tab (V2CircleCrew), between Birthdays and
/// Members: the `title-2` heading, then the circles you're in as tiles,
/// two per row (`AppTileGrid`), oldest first, and the New circle tile
/// after them (`AppAddTile`). You only ever see circles you're in; with
/// none, the section is just the New circle tile.
class CrewCircles extends StatelessWidget {
  const CrewCircles({
    super.key,
    required this.circles,
    required this.group,
    required this.personId,
    required this.onOpen,
    required this.onNew,
  });

  final List<Circle> circles;
  final CrewGroup group;
  final String? personId;

  /// Opens a circle, by its id.
  final ValueChanged<String> onOpen;

  /// Opens New circle.
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeading(strings.circlesHeading),
        AppTileGrid(
          // New circle keeps its own height beside a taller circle.
          matchHeights: false,
          tiles: [
            for (final circle in circles)
              CircleTile(
                name: circle.name,
                count: circle.memberCount,
                people: circlePeople(circle, group, personId),
                onTap: () => onOpen(circle.id),
              ),
            AppAddTile(label: strings.circleNew, onTap: onNew),
          ],
        ),
      ],
    );
  }
}
