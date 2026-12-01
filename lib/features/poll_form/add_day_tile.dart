import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'offered_day_tile.dart';

/// The Add tile at the end of Start a poll's strip (MvpPollNew,
/// MvpPollNewEmpty): a `date-tile-lg` tile on `fill` with `radius-md`
/// corners and no edge, the plus in `text` in the middle, and "Add" under
/// it in `caption`, `text-muted`, `space-1` below. It opens the phone's
/// own date picker ([onTap]).
///
/// It keeps the same room above and at its end as an offered day does
/// ([offeredDayRoom]), so the two line up in the strip.
///
/// The board's plus is 22 points; the nearest icon token is `icon-md`.
class AddDayTile extends StatelessWidget {
  const AddDayTile({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Padding(
      padding: offeredDayRoom,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space1,
        children: [
          Pressable(
            onTap: onTap,
            semanticLabel: strings.pollFormAddDay,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: AppSizes.dateTileLg,
                minHeight: AppSizes.dateTileLg + AppSpacing.space1,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.fill,
                  borderRadius: BorderRadius.circular(AppRadii.radiusMd),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [AppIcon(AppIcons.plus, color: c.text)],
                ),
              ),
            ),
          ),
          ExcludeSemantics(
            child: Text(
              strings.pollFormAdd,
              maxLines: 1,
              softWrap: false,
              style: AppTextStyles.caption.copyWith(color: c.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
