import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../list_row/app_list_group.dart';
import 'quiet_start.dart';
import 'skeleton_row.dart';

/// A list group that is on its way (Loading README, Skeleton; Loading
/// preview): [rows] skeleton rows in a `surface` group with the `outline`
/// edge, for the first load of a list.
///
/// It shows nothing for its first 300 ms. Screen readers hear
/// [semanticLabel] once ("Loading events"), or "Loading" without one, not
/// once per row. It holds still for now; the pulse comes with the first
/// screen that shows it.
class SkeletonList extends StatelessWidget {
  const SkeletonList({
    super.key,
    this.rows = 3,
    this.avatars = true,
    this.details = true,
    this.semanticLabel,
    this.holds,
  }) : assert(rows > 0);

  /// As many rows as fill the space, so the list doesn't grow when it
  /// lands.
  final int rows;

  /// Whether the real rows start with an avatar.
  final bool avatars;

  /// Whether the real rows have a second line.
  final bool details;
  final String? semanticLabel;

  /// A real row with sample words, so each skeleton row is as tall as a
  /// row that lands (`SkeletonRow.holds`).
  final Widget? holds;

  @override
  Widget build(BuildContext context) {
    return QuietStart(
      child: Semantics(
        container: true,
        liveRegion: true,
        label: semanticLabel ?? AppLocalizations.of(context).loadingLabel,
        child: ExcludeSemantics(
          child: AppListGroup(
            children: [
              for (var i = 0; i < rows; i++)
                SkeletonRow(
                  index: i,
                  avatar: avatars,
                  detail: details,
                  holds: holds,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
