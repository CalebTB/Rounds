import 'package:material_ui/material_ui.dart';

import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'event_summary.dart';
import 'poll_date_tile.dart';

/// What a date poll's card holds while it has no day yet (MvpEvents' Game
/// night), on the Events tab and under Home's Coming up: the "?" tile
/// (`PollDateTile`), the title in `body-strong`, "Picking a day · 3 to
/// choose from" in `footnote` and `text-muted`, and, until you have voted
/// on a day, the compact `coral-tint` Vote chip, `space-3` apart.
///
/// The title and the line keep to one line each and end in "…", and the
/// chip and the tile give way as an event card's do (`TextAndEnd`). Once
/// you have voted there is no chip: nothing waits on you until the host
/// picks the day.
class PollCardBody extends StatelessWidget {
  const PollCardBody({super.key, required this.summary, required this.zone});

  final EventSummary summary;
  final PhoneTimeZone zone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final options = summary.poll?.options ?? const [];
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        OneLineText(
          summary.event.title,
          style: AppTextStyles.bodyStrong.copyWith(color: c.text),
        ),
        OneLineText(
          strings.eventCardPollLine(options.length),
          style: AppTextStyles.footnote.copyWith(color: c.textMuted),
        ),
      ],
    );
    final tile = PollDateTile(
      firstDay: options.isEmpty ? null : options.first.start.dayIn(zone),
    );
    return TextAndEnd(
      endLeads: true,
      endMaxShare: null,
      beside: AppSpacing.space3,
      underGap: AppSpacing.space3,
      end: tile,
      text: summary.answeredPoll
          ? words
          : TextAndEnd(
              text: words,
              end: AppChip(
                label: strings.eventCardPollVote,
                tone: AppChipTone.needsYou,
                compact: true,
              ),
            ),
    );
  }
}
