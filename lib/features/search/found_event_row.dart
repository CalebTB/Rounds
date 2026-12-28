import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'marked_text.dart';
import 'search_card.dart';
import 'search_field.dart';
import 'search_results.dart';
import 'search_words.dart';

/// A found event: its date tile, its name and its day and place, with
/// what matched marked (V2SearchResults). A cancelled one is struck
/// through with its chip, on the past tile. At large text the tile is
/// left out (V2SearchLarge) and the chip sits under the words.
class FoundEventRow extends ConsumerWidget {
  const FoundEventRow({
    super.key,
    required this.event,
    required this.query,
    required this.onOpen,
  });

  final FoundEvent event;
  final String query;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final zone = ref.watch(phoneTimeZoneProvider);
    final today = PhoneToday.of(ref.watch(clockProvider), zone);
    final stacked = searchIsStacked(context);
    final day = event.start?.dayIn(zone);
    final line = strings.searchEventLine(event, zone, today);
    final title = AppTextStyles.bodyStrong.copyWith(
      color: event.isCancelled ? c.textMuted : c.text,
      decoration: event.isCancelled ? TextDecoration.lineThrough : null,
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
              day == null
                  ? SearchKindTile(
                      ground: c.coralTint,
                      ink: c.coralInk,
                      icon: AppIcon(
                        AppIcons.calendar,
                        size: SearchAmounts.kindIcon,
                        color: c.coralInk,
                      ),
                    )
                  : DateTile(
                      day: day,
                      today: today.day,
                      state: event.isCancelled
                          ? DateTileState.past
                          : DateTileState.answered,
                    ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  MarkedText(event.title, query: query, style: title),
                  if (line != null)
                    MarkedText(
                      line,
                      query: query,
                      style: AppTextStyles.footnote.copyWith(
                        color: c.textMuted,
                      ),
                    ),
                  // At large text the chip has no room beside the words, and
                  // on the smallest phone at the largest text it is wider
                  // than the card: it shrinks to fit rather than be cut.
                  if (event.isCancelled && stacked)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.space2),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: AppChip(
                          label: strings.eventChipCancelled,
                          compact: true,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (event.isCancelled && !stacked)
              AppChip(label: strings.eventChipCancelled, compact: true),
          ],
        ),
      ),
    );
  }
}
