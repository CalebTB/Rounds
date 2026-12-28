import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'marked_text.dart';
import 'search_card.dart';
import 'search_field.dart';
import 'search_results.dart';

/// A found place: its pin, its name and address with what matched marked,
/// and how many events were there (V2SearchResults). At large text the
/// count goes under the words.
class FoundPlaceRow extends StatelessWidget {
  const FoundPlaceRow({
    super.key,
    required this.place,
    required this.query,
    required this.onOpen,
  });

  final FoundPlace place;
  final String query;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final stacked = searchIsStacked(context);
    final line = place.line;
    final count = Text(
      strings.searchPlaceEvents(place.eventCount),
      style: AppTextStyles.caption.copyWith(color: c.textMuted),
    );
    return Pressable(
      onTap: onOpen,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: stacked ? AppSpacing.space4 : AppSpacing.space3,
          vertical: AppSpacing.space3,
        ),
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            if (!stacked)
              SearchKindTile(
                ground: c.mintTint,
                ink: c.mintInk,
                icon: AppIcon(
                  AppIcons.searchPlace,
                  size: SearchAmounts.kindIcon,
                  color: c.mintInk,
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  MarkedText(
                    place.title,
                    query: query,
                    style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                  ),
                  if (line != null)
                    MarkedText(
                      line,
                      query: query,
                      style: AppTextStyles.footnote.copyWith(
                        color: c.textMuted,
                      ),
                    ),
                  if (stacked) count,
                ],
              ),
            ),
            if (!stacked) count,
          ],
        ),
      ),
    );
  }
}
