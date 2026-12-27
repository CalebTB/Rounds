import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'search_card.dart';
import 'search_results.dart';
import 'search_section.dart';

/// The grey shapes while the first results load (V2SearchLoading): each
/// leading kind's heading over a card of rows, two events and three
/// messages, in the order [kinds] gives them. It shows only once the wait
/// has lasted `LoadingTiming.quietFor` (`QuietStart`).
class SearchSkeleton extends StatelessWidget {
  const SearchSkeleton({super.key, required this.kinds});

  /// The kinds as the results will order them. Places aren't drawn.
  final List<SearchKind> kinds;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return QuietStart(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          for (final kind in kinds)
            if (kind != SearchKind.places) ...[
              SearchSectionHeading(
                title: kind == SearchKind.events
                    ? strings.searchKindEvents
                    : strings.searchKindMessages,
              ),
              SearchCard(
                children: [
                  for (
                    var row = 0;
                    row <
                        (kind == SearchKind.events
                            ? SearchAmounts.loadingEvents
                            : SearchAmounts.loadingMessages);
                    row++
                  )
                    _LoadingRow(event: kind == SearchKind.events),
                ],
              ),
            ],
        ],
      ),
    );
  }
}

class _LoadingRow extends StatelessWidget {
  const _LoadingRow({required this.event});

  /// A date tile's shape leads it, rather than a face's circle.
  final bool event;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.space3),
    child: Row(
      spacing: AppSpacing.space3,
      children: [
        if (event)
          const SkeletonBlock(
            width: AppSizes.dateTile,
            height: SearchAmounts.loadingTileHeight,
            radius: AppRadii.radiusSm,
          )
        else
          const SkeletonBlock.circle(size: AppSizes.avatarSm),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space2,
            children: [
              FractionallySizedBox(
                widthFactor: SearchAmounts.loadingTitleWidth,
                child: SkeletonBlock(
                  height: SearchAmounts.loadingTitleHeight,
                  radius: AppRadii.radiusPill,
                ),
              ),
              FractionallySizedBox(
                widthFactor: SearchAmounts.loadingLineWidth,
                child: SkeletonBlock(
                  height: SearchAmounts.loadingLineHeight,
                  radius: AppRadii.radiusPill,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
