import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'recent_place.dart';

/// What the Where sheet offers while a place's name is being typed
/// (V2WhereMatch): in one bordered list, "Use" with the words typed, under
/// a pencil, which keeps them and goes on to the address, then the recent
/// places they match, each under a clock. A tap on a place calls [onPick].
///
/// The places have no × here: one is taken off the list where all of
/// them show (V2Where).
class PlaceMatchesList extends StatelessWidget {
  const PlaceMatchesList({
    super.key,
    required this.typed,
    required this.matches,
    required this.onUseOwn,
    required this.onPick,
  });

  /// The words typed, trimmed.
  final String typed;
  final List<RecentPlace> matches;
  final VoidCallback onUseOwn;
  final ValueChanged<RecentPlace> onPick;

  @override
  Widget build(BuildContext context) {
    return AppMenuList(
      children: [
        AppMenuRow(
          icon: AppIcons.edit,
          title: AppLocalizations.of(context).placesUseOwn(typed),
          strong: true,
          titleMaxLines: 1,
          onTap: onUseOwn,
        ),
        for (final place in matches)
          AppMenuRow(
            key: ValueKey(place.key),
            icon: AppIcons.clock,
            title: place.title,
            detail: place.detail,
            strong: true,
            titleMaxLines: 1,
            detailMaxLines: 1,
            onTap: () => onPick(place),
          ),
      ],
    );
  }
}
