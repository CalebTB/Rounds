import 'package:material_ui/material_ui.dart';

import '../../core/theme/place_amounts.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'recent_place.dart';
import 'recent_places_list.dart';

/// "Recent places" in the Where sheet (V2Where, V2WhereRemoved): the
/// heading in `label` and `text-muted`, `space-1` in and `button-sm` tall,
/// and `space-1` under it the places in one bordered list, each with a
/// clock, its name over its address, and a × that takes it off the list.
///
/// A tap on a place calls [onPick]. The × folds the place away and the
/// ones under it close up, the sheet getting shorter with it; Undo pops in
/// at the heading's end for a few seconds and unfolds the place where it
/// was (Motion 79 · Recent places). With every place removed the list
/// folds too, and the heading stays while Undo does.
class RecentPlacesSection extends StatelessWidget {
  const RecentPlacesSection({
    super.key,
    required this.list,
    required this.onPick,
  });

  final RecentPlacesList list;
  final ValueChanged<RecentPlace> onPick;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final places = list.shown;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.buttonSm),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: AppSpacing.space1),
            child: Row(
              spacing: AppSpacing.space3,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      strings.placesRecentHeading,
                      style: AppTextStyles.label.copyWith(
                        color: context.colors.textMuted,
                      ),
                    ),
                  ),
                ),
                _Undo(shows: list.canUndo, onTap: list.undo),
              ],
            ),
          ),
        ),
        Unfold(
          open: places.isNotEmpty,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space1),
            child: AppMenuList(
              children: [
                UnfoldingList(
                  children: [
                    for (final place in places)
                      AppMenuRow(
                        key: ValueKey(place.key),
                        icon: AppIcons.clock,
                        title: place.title,
                        detail: place.detail,
                        strong: true,
                        titleMaxLines: 1,
                        detailMaxLines: 1,
                        onTap: () => onPick(place),
                        endButton: AppMenuRowButton(
                          icon: AppIcons.close,
                          semanticLabel: strings.placesRemove(place.title),
                          onTap: () => list.remove(place),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Undo by the heading (V2WhereRemoved): `label` in `text` on a `fill`
/// pill, `button-sm` tall with `space-3` either side. It pops in from
/// `PlaceAmounts.undoPopFrom` on `easePop` in `durationFast` and fades
/// away in `durationFast` (Motion 79). With Reduce Motion on it only
/// fades.
class _Undo extends StatelessWidget {
  const _Undo({required this.shows, required this.onTap});

  final bool shows;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easePop,
    );
    final c = context.colors;
    return KeptSwitcher(
      duration: plan.duration,
      switchInCurve: plan.curve,
      switchOutCurve: AppEasing.easeSettle,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: plan.moves
            ? ScaleTransition(
                scale: animation.drive(
                  Tween(begin: PlaceAmounts.undoPopFrom, end: 1),
                ),
                child: child,
              )
            : child,
      ),
      child: !shows
          ? null
          : TapSlop(
              key: const ValueKey('undo'),
              child: Pressable(
                onTap: onTap,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.fill,
                    borderRadius: BorderRadius.circular(AppRadii.radiusPill),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.buttonSm,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.space3,
                      ),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          AppLocalizations.of(context).placesUndo,
                          style: AppTextStyles.label.copyWith(color: c.text),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
