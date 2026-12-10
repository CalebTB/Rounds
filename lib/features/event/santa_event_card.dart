import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../santa/models/santa_answer.dart';
import '../santa/models/santa_detail.dart';
import '../santa/screen/santa_navigation.dart';
import '../santa/screen/santa_words.dart';
import '../santa/state/santa_answer_controller.dart';
import 'event_tab.dart';

/// The Secret Santa card on the event page (MvpSantaEvent), for an event
/// with Secret Santa on: "Secret Santa" in `headline` with a chip saying
/// where you stand ("Are you in?", "You're in", "Not this year" or "Names
/// are drawn"), the `footnote` line "$30 limit · 6 in · names not drawn
/// yet", and the chevron. The board keeps the line to one, cut with "…";
/// here it wraps at the larger text sizes instead, so the limit and the
/// count are never cut off. The whole card opens the Secret
/// Santa screen inside the tab the page is in.
///
/// Until the Secret Santa has loaded, and if it can't, the card shows its
/// heading alone and still opens the screen, which has its own loading
/// and error states.
class SantaEventCard extends ConsumerWidget {
  const SantaEventCard({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final detail = ref.watch(shownSantaProvider(eventId)).value;
    final summary = detail == null ? null : strings.eventSantaSummary(detail);
    return AppCard(
      kind: AppCardKind.section,
      onTap: () => openSanta(
        context,
        tabRoot: EventTab.of(context).root,
        eventId: eventId,
      ),
      // A chip wider than the room beside the chevron (the largest text
      // on the smallest phone) moves to its own line across the card,
      // under the heading, since a chip never wraps or truncates
      // (Sprint 16.7).
      child: LayoutBuilder(
        builder: (context, constraints) {
          final chip = detail == null ? null : _chipOf(strings, detail);
          final room =
              constraints.maxWidth - AppSizes.iconSm - AppSpacing.space3;
          final chipFits =
              chip == null ||
              AppChip.widthOf(
                    context,
                    chip.label,
                    compact: true,
                    showCheck: chip.showCheck,
                  ) <=
                  room;
          final heading = Semantics(
            header: true,
            child: Text(
              strings.eventSantaTitle,
              style: AppTextStyles.headline.copyWith(color: c.text),
            ),
          );
          final line = summary == null
              ? null
              : Text(
                  summary,
                  style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                );
          if (!chipFits) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.space1,
              children: [
                Row(
                  spacing: AppSpacing.space3,
                  children: [
                    Expanded(child: heading),
                    const AppRowChevron(),
                  ],
                ),
                chip,
                ?line,
              ],
            );
          }
          return Row(
            spacing: AppSpacing.space3,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: AppSpacing.space2,
                      runSpacing: AppSpacing.space1,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [heading, ?chip],
                    ),
                    ?line,
                  ],
                ),
              ),
              const AppRowChevron(),
            ],
          );
        },
      ),
    );
  }

  static AppChip _chipOf(AppLocalizations strings, SantaDetail detail) {
    if (detail.isDrawn) {
      return AppChip(
        label: strings.eventSantaDrawn,
        tone: AppChipTone.positive,
        compact: true,
      );
    }
    return switch (detail.myAnswer) {
      null => AppChip(
        label: strings.eventSantaAsk,
        tone: AppChipTone.needsYou,
        compact: true,
      ),
      SantaAnswer.joined => AppChip(
        label: strings.eventSantaYoureIn,
        tone: AppChipTone.positive,
        compact: true,
        showCheck: true,
      ),
      SantaAnswer.notThisYear => AppChip(
        label: strings.eventSantaNotThisYear,
        compact: true,
      ),
    };
  }
}
